/*
 * Lightweight event-driven PulseAudio/PipeWire spectrum visualiser for Waybar / Quickshell.
 * - Monitors the ChatMix "Game" channel (Game.monitor) when present so Discord/Chat voice never triggers it,
 *   and falls back to the active default sink's monitor when the headset/ChatMix is off.
 * - Disconnects capture stream completely (0% CPU) when no uncorked stream is active or sink is muted.
 * - Scales bar heights relative to system/stream volume via a fixed full-scale reference (no AGC).
 * - Auto-hides during silence (>1.2s) and renders a 6-band spectrum when active.
 */
#define _GNU_SOURCE
#include <math.h>
#include <pulse/pulseaudio.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <unistd.h>

#define SAMPLE_RATE 16000
#define FFT_N       512
#define NUM_BANDS   6
#define SILENCE_FRAMES_LIMIT  38 /* ~1.2s at ~31 fps */
#define SILENCE_RMS_THRESHOLD 0.00004f /* ~-88 dBFS: lets quiet ~10% audio show, hides silence & ~1% */
#define FULL_SCALE_REF        0.055f   /* Fixed reference calibrated for loud music at 100% volume */
#define DISPLAY_FLOOR         0.05f    /* Tiny noise-floor offset (~5% perceptual) */

static const char *BARS[8] = {
    "\xe2\x96\x81", /* ▁ */
    "\xe2\x96\x82", /* ▂ */
    "\xe2\x96\x83", /* ▃ */
    "\xe2\x96\x84", /* ▄ */
    "\xe2\x96\x85", /* ▅ */
    "\xe2\x96\x86", /* ▆ */
    "\xe2\x96\x87", /* ▇ */
    "\xe2\x96\x88"  /* █ */
};

/* Frequency band edges in Hz (sub-bass -> air/treble) */
static const float BAND_EDGES[NUM_BANDS + 1] = {
    45.0f, 125.0f, 315.0f, 800.0f, 2000.0f, 5000.0f, 7600.0f
};

/* Per-band perceptual tilt compensation (boost highs slightly so treble dances alongside bass) */
static const float BAND_WEIGHT[NUM_BANDS] = {
    0.85f, 1.05f, 1.30f, 1.75f, 2.50f, 3.20f
};

static float hann_win[FFT_N];
static float cos_tbl[FFT_N / 2][FFT_N];
static float sin_tbl[FFT_N / 2][FFT_N];
static int   band_bin_lo[NUM_BANDS];
static int   band_bin_hi[NUM_BANDS];

static float ring_buf[FFT_N];
static int   ring_fill = 0;
static float smoothed[NUM_BANDS] = {0};
static int   silence_frames = SILENCE_FRAMES_LIMIT + 1;

static pa_mainloop     *mainloop_g = NULL;
static pa_context      *context_g  = NULL;
static pa_stream       *stream_g   = NULL;
static char             current_sink_monitor[256] = "";
static char             game_sink_monitor[256] = "";
static uint32_t         game_sink_idx = PA_INVALID_INDEX;
static int              found_active_input = 0;
static int              query_in_flight = 0;
static int              pending_refresh = 0;
static char             last_json[256] = "";

static void init_dsp_tables(void) {
    const float two_pi = 6.28318530718f;
    for (int n = 0; n < FFT_N; n++) {
        hann_win[n] = 0.5f * (1.0f - cosf(two_pi * (float)n / (float)(FFT_N - 1)));
    }
    int max_bin = 1;
    for (int b = 0; b < NUM_BANDS; b++) {
        int lo = (int)floorf(BAND_EDGES[b] * (float)FFT_N / (float)SAMPLE_RATE);
        int hi = (int)ceilf(BAND_EDGES[b + 1] * (float)FFT_N / (float)SAMPLE_RATE);
        if (lo < 1) lo = 1;
        if (hi <= lo) hi = lo + 1;
        if (hi >= FFT_N / 2) hi = (FFT_N / 2) - 1;
        band_bin_lo[b] = lo;
        band_bin_hi[b] = hi;
        if (hi > max_bin) max_bin = hi;
    }
    for (int k = 1; k <= max_bin; k++) {
        for (int n = 0; n < FFT_N; n++) {
            float ang = two_pi * (float)k * (float)n / (float)FFT_N;
            cos_tbl[k][n] = cosf(ang);
            sin_tbl[k][n] = sinf(ang);
        }
    }
}

static void emit_json(const char *text, const char *cls) {
    char buf[256];
    snprintf(buf, sizeof(buf), "{\"text\": \"%s\", \"class\": \"%s\"}\n", text, cls);
    if (strcmp(buf, last_json) != 0) {
        strcpy(last_json, buf);
        fputs(buf, stdout);
        fflush(stdout);
    }
}

static void stop_capture_stream(void) {
    if (stream_g) {
        pa_stream *s = stream_g;
        stream_g = NULL;
        pa_stream_set_read_callback(s, NULL, NULL);
        pa_stream_set_state_callback(s, NULL, NULL);
        pa_stream_disconnect(s);
        pa_stream_unref(s);
    }
    current_sink_monitor[0] = '\0';
    ring_fill = 0;
    memset(smoothed, 0, sizeof(smoothed));
    emit_json("", "idle");
}

static void process_frame(const float *samples) {
    float rms_acc = 0.0f;
    float windowed[FFT_N];
    for (int n = 0; n < FFT_N; n++) {
        float s = samples[n];
        rms_acc += s * s;
        windowed[n] = s * hann_win[n];
    }
    float rms = sqrtf(rms_acc / (float)FFT_N);

    if (rms < SILENCE_RMS_THRESHOLD) {
        if (silence_frames <= SILENCE_FRAMES_LIMIT)
            silence_frames++;
        if (silence_frames > SILENCE_FRAMES_LIMIT) {
            memset(smoothed, 0, sizeof(smoothed));
            emit_json("", "idle");
            return;
        }
    } else {
        silence_frames = 0;
    }

    float raw_band[NUM_BANDS] = {0};

    for (int b = 0; b < NUM_BANDS; b++) {
        int lo = band_bin_lo[b];
        int hi = band_bin_hi[b];
        /* Step bins coarsely at high frequencies so total ops stay tiny */
        int step = (hi - lo > 12) ? ((hi - lo) / 8) : 1;
        float sum_mag = 0.0f;
        int count = 0;
        for (int k = lo; k <= hi; k += step) {
            float re = 0.0f, im = 0.0f;
            const float *ct = cos_tbl[k];
            const float *st = sin_tbl[k];
            for (int n = 0; n < FFT_N; n++) {
                re += windowed[n] * ct[n];
                im -= windowed[n] * st[n];
            }
            sum_mag += sqrtf(re * re + im * im) / (float)(FFT_N / 2);
            count++;
        }
        float val = (count > 0 ? (sum_mag / (float)count) : 0.0f) * BAND_WEIGHT[b];
        raw_band[b] = val;
    }

    char out[64] = "";
    for (int b = 0; b < NUM_BANDS; b++) {
        /* Invert PipeWire's cubic volume curve via cbrtf against a fixed reference */
        float level = (raw_band[b] > 0.0f) ? cbrtf(raw_band[b] / FULL_SCALE_REF) : 0.0f;
        float norm = (level - DISPLAY_FLOOR) / (1.0f - DISPLAY_FLOOR);
        if (norm < 0.0f) norm = 0.0f;
        if (norm > 1.0f) norm = 1.0f;

        if (norm > smoothed[b])
            smoothed[b] = smoothed[b] * 0.32f + norm * 0.68f; /* crisp attack */
        else
            smoothed[b] = smoothed[b] * 0.74f + norm * 0.26f; /* smooth gravity decay */

        int idx = (int)(smoothed[b] * 7.99f);
        if (idx < 0) idx = 0;
        if (idx > 7) idx = 7;
        strcat(out, BARS[idx]);
    }

    emit_json(out, "playing");
}

static void stream_read_cb(pa_stream *s, size_t length, void *userdata) {
    (void)length;
    (void)userdata;
    const void *data = NULL;
    size_t nbytes = 0;

    while (pa_stream_peek(s, &data, &nbytes) >= 0 && nbytes > 0) {
        if (data) {
            const float *samples = (const float *)data;
            size_t count = nbytes / sizeof(float);
            size_t pos = 0;
            while (pos < count) {
                size_t need = (size_t)(FFT_N - ring_fill);
                size_t take = (count - pos < need) ? (count - pos) : need;
                memcpy(&ring_buf[ring_fill], &samples[pos], take * sizeof(float));
                ring_fill += (int)take;
                pos += take;
                if (ring_fill >= FFT_N) {
                    process_frame(ring_buf);
                    /* 50% overlap (256 samples = 16ms hop -> ~31-62 fps smooth response) */
                    memmove(ring_buf, &ring_buf[FFT_N / 2], (FFT_N / 2) * sizeof(float));
                    ring_fill = FFT_N / 2;
                }
            }
        } else {
            /* Hole in buffer */
            ring_fill = 0;
        }
        pa_stream_drop(s);
    }
}

static void stream_state_cb(pa_stream *s, void *userdata) {
    (void)userdata;
    if (s != stream_g)
        return;
    pa_stream_state_t st = pa_stream_get_state(s);
    if (st == PA_STREAM_FAILED || st == PA_STREAM_TERMINATED) {
        stop_capture_stream();
    }
}

static void start_capture_stream(pa_context *c, const char *monitor_source) {
    if (stream_g && strcmp(current_sink_monitor, monitor_source) == 0) {
        pa_stream_state_t st = pa_stream_get_state(stream_g);
        if (st == PA_STREAM_READY || st == PA_STREAM_CREATING)
            return;
    }

    stop_capture_stream();

    pa_sample_spec ss = {
        .format = PA_SAMPLE_FLOAT32LE,
        .rate = SAMPLE_RATE,
        .channels = 1
    };

    stream_g = pa_stream_new(c, "waybar-visualiser", &ss, NULL);
    if (!stream_g)
        return;

    strncpy(current_sink_monitor, monitor_source, sizeof(current_sink_monitor) - 1);
    current_sink_monitor[sizeof(current_sink_monitor) - 1] = '\0';

    pa_stream_set_state_callback(stream_g, stream_state_cb, NULL);
    pa_stream_set_read_callback(stream_g, stream_read_cb, NULL);

    pa_buffer_attr attr = {
        .maxlength = (uint32_t)-1,
        .tlength   = (uint32_t)-1,
        .prebuf    = (uint32_t)-1,
        .minreq    = (uint32_t)-1,
        .fragsize  = 256 * sizeof(float) /* ~16ms low-latency chunks */
    };

    pa_stream_flags_t flags = (pa_stream_flags_t)(
        PA_STREAM_ADJUST_LATENCY | PA_STREAM_DONT_INHIBIT_AUTO_SUSPEND
    );

    if (pa_stream_connect_record(stream_g, monitor_source, &attr, flags) < 0) {
        stop_capture_stream();
    }
}

static void refresh_active_streams(pa_context *c);

static void finish_query(pa_context *c) {
    query_in_flight = 0;
    if (pending_refresh) {
        pending_refresh = 0;
        refresh_active_streams(c);
    }
}

static int is_ignored_loopback(const pa_sink_input_info *i) {
    if (!i->proplist)
        return 0;
    const char *app = pa_proplist_gets(i->proplist, PA_PROP_APPLICATION_NAME);
    const char *media = pa_proplist_gets(i->proplist, PA_PROP_MEDIA_NAME);
    const char *role = pa_proplist_gets(i->proplist, PA_PROP_MEDIA_ROLE);

    if (role && strcmp(role, "filter") == 0)
        return 1;
    if (app && (strstr(app, "linuxmix") || strstr(app, "loopback") || strstr(app, "Peak detect")))
        return 1;
    if (media && (strstr(media, "loopback") || strstr(media, "Peak detect") || strstr(media, "output.Game") || strstr(media, "output.Chat")))
        return 1;
    return 0;
}

static void sink_input_list_cb(pa_context *c, const pa_sink_input_info *i, int eol, void *userdata) {
    (void)userdata;
    if (eol < 0) {
        stop_capture_stream();
        finish_query(c);
        return;
    }
    if (eol > 0) {
        if (found_active_input && game_sink_monitor[0] != '\0') {
            start_capture_stream(c, game_sink_monitor);
        } else {
            stop_capture_stream();
        }
        finish_query(c);
        return;
    }

    if (!i || i->corked || i->mute || i->sink != game_sink_idx || is_ignored_loopback(i))
        return;

    found_active_input = 1;
}

static void record_target_sink(const pa_sink_info *i) {
    if (i->mute) {
        game_sink_idx = PA_INVALID_INDEX;
        return;
    }
    game_sink_idx = i->index;
    if (i->monitor_source_name && i->monitor_source_name[0] != '\0') {
        strncpy(game_sink_monitor, i->monitor_source_name, sizeof(game_sink_monitor) - 1);
        game_sink_monitor[sizeof(game_sink_monitor) - 1] = '\0';
    } else if (i->name && i->name[0] != '\0') {
        snprintf(game_sink_monitor, sizeof(game_sink_monitor), "%s.monitor", i->name);
    }
}

static void query_sink_inputs_or_stop(pa_context *c) {
    if (game_sink_idx == PA_INVALID_INDEX) {
        stop_capture_stream();
        finish_query(c);
        return;
    }
    pa_operation *op = pa_context_get_sink_input_info_list(c, sink_input_list_cb, NULL);
    if (op) {
        pa_operation_unref(op);
    } else {
        stop_capture_stream();
        finish_query(c);
    }
}

static void fallback_sink_info_cb(pa_context *c, const pa_sink_info *i, int eol, void *userdata) {
    (void)userdata;
    if (eol < 0) {
        stop_capture_stream();
        finish_query(c);
        return;
    }
    if (eol == 0 && i) {
        record_target_sink(i);
        return;
    }
    if (eol > 0) {
        query_sink_inputs_or_stop(c);
    }
}

static void server_info_cb(pa_context *c, const pa_server_info *info, void *userdata) {
    (void)userdata;
    if (!info || !info->default_sink_name || info->default_sink_name[0] == '\0') {
        stop_capture_stream();
        finish_query(c);
        return;
    }
    pa_operation *op = pa_context_get_sink_info_by_name(c, info->default_sink_name, fallback_sink_info_cb, NULL);
    if (op) {
        pa_operation_unref(op);
    } else {
        stop_capture_stream();
        finish_query(c);
    }
}

static void game_sink_info_cb(pa_context *c, const pa_sink_info *i, int eol, void *userdata) {
    (void)userdata;
    if (eol < 0) {
        /* "Game" virtual sink is absent (e.g. headset/ChatMix off); fall back to active default sink */
        pa_operation *op = pa_context_get_server_info(c, server_info_cb, NULL);
        if (op) {
            pa_operation_unref(op);
        } else {
            stop_capture_stream();
            finish_query(c);
        }
        return;
    }
    if (eol == 0 && i) {
        record_target_sink(i);
        return;
    }
    if (eol > 0) {
        query_sink_inputs_or_stop(c);
    }
}

static void refresh_active_streams(pa_context *c) {
    if (query_in_flight) {
        pending_refresh = 1;
        return;
    }
    query_in_flight = 1;
    found_active_input = 0;
    game_sink_idx = PA_INVALID_INDEX;
    game_sink_monitor[0] = '\0';
    pa_operation *op = pa_context_get_sink_info_by_name(c, "Game", game_sink_info_cb, NULL);
    if (op)
        pa_operation_unref(op);
    else
        query_in_flight = 0;
}

static void subscribe_cb(pa_context *c, pa_subscription_event_type_t t, uint32_t idx, void *userdata) {
    (void)idx;
    (void)userdata;
    pa_subscription_event_type_t fac = t & PA_SUBSCRIPTION_EVENT_FACILITY_MASK;
    if (fac == PA_SUBSCRIPTION_EVENT_SINK_INPUT || fac == PA_SUBSCRIPTION_EVENT_SINK || fac == PA_SUBSCRIPTION_EVENT_SERVER) {
        refresh_active_streams(c);
    }
}

static void state_cb(pa_context *c, void *userdata) {
    pa_mainloop *ml = (pa_mainloop *)userdata;
    switch (pa_context_get_state(c)) {
        case PA_CONTEXT_READY:
            pa_context_set_subscribe_callback(c, subscribe_cb, NULL);
            {
                pa_operation *op = pa_context_subscribe(
                    c,
                    (pa_subscription_mask_t)(PA_SUBSCRIPTION_MASK_SINK_INPUT | PA_SUBSCRIPTION_MASK_SINK | PA_SUBSCRIPTION_MASK_SERVER),
                    NULL,
                    NULL
                );
                if (op) pa_operation_unref(op);
            }
            refresh_active_streams(c);
            break;
        case PA_CONTEXT_FAILED:
        case PA_CONTEXT_TERMINATED:
            stop_capture_stream();
            pa_mainloop_quit(ml, 1);
            break;
        default:
            break;
    }
}

static void stdout_hup_cb(pa_mainloop_api *api, pa_io_event *e, int fd, pa_io_event_flags_t events, void *userdata) {
    (void)api;
    (void)e;
    (void)fd;
    (void)userdata;
    if (events & (PA_IO_EVENT_HANGUP | PA_IO_EVENT_ERROR)) {
        exit(0);
    }
}

int main(void) {
    prctl(PR_SET_PDEATHSIG, SIGTERM);
    signal(SIGPIPE, SIG_DFL);
    init_dsp_tables();
    emit_json("", "idle");

    for (;;) {
        mainloop_g = pa_mainloop_new();
        pa_mainloop_api *api = pa_mainloop_get_api(mainloop_g);
        pa_io_event *hup_ev = api->io_new(api, STDOUT_FILENO, (pa_io_event_flags_t)(PA_IO_EVENT_HANGUP | PA_IO_EVENT_ERROR), stdout_hup_cb, NULL);

        context_g = pa_context_new(api, "waybar-visualiser");
        query_in_flight = 0;
        pending_refresh = 0;

        pa_context_set_state_callback(context_g, state_cb, mainloop_g);
        if (pa_context_connect(context_g, NULL, PA_CONTEXT_NOFLAGS, NULL) >= 0) {
            int ret = 0;
            pa_mainloop_run(mainloop_g, &ret);
        }

        stop_capture_stream();
        if (hup_ev)
            api->io_free(hup_ev);
        pa_context_unref(context_g);
        context_g = NULL;
        pa_mainloop_free(mainloop_g);
        mainloop_g = NULL;
        sleep(1);
    }
    return 0;
}
