/*
 * Native libpulse Waybar watcher for Game / Chat ChatMix sink volumes.
 * Emits one JSON line per volume or headset power state change with zero subprocess overhead.
 */
#include <glob.h>
#include <math.h>
#include <pulse/pulseaudio.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <unistd.h>

static int game_vol = -1;
static int chat_vol = -1;
static int headset_online = -1;
static int last_game = -2;
static int last_chat = -2;
static int last_online = -2;
static uint32_t game_idx = PA_INVALID_INDEX;
static uint32_t chat_idx = PA_INVALID_INDEX;
static int pending_queries = 0;

static int check_headset_online(void) {
    glob_t g;
    int online = 0;
    if (glob("/sys/class/power_supply/steelseries_headset_battery_*/status", 0, NULL, &g) == 0) {
        for (size_t i = 0; i < g.gl_pathc; i++) {
            FILE *f = fopen(g.gl_pathv[i], "r");
            if (f) {
                char buf[64] = {0};
                if (fgets(buf, sizeof(buf), f)) {
                    buf[strcspn(buf, "\r\n")] = '\0';
                    if (buf[0] != '\0' && strcmp(buf, "Unknown") != 0)
                        online = 1;
                }
                fclose(f);
            }
            if (online)
                break;
        }
        globfree(&g);
    }
    return online;
}

static void signal_headset_battery(void) {
    FILE *p = popen("pkill -RTMIN+9 waybar 2>/dev/null", "r");
    if (p)
        pclose(p);
}

static void emit_if_changed(void) {
    if (game_vol == last_game && chat_vol == last_chat && headset_online == last_online)
        return;

    int online_changed = (last_online != -2 && headset_online != last_online);
    last_game = game_vol;
    last_chat = chat_vol;
    last_online = headset_online;

    if (online_changed)
        signal_headset_battery();

    if (!headset_online || game_vol < 0 || chat_vol < 0) {
        const char *reason = !headset_online
            ? "ChatMix: Headset off / standby"
            : "ChatMix: Game/Chat sinks inactive\\nLeft-click: enable via linuxmix • Right-click: pavucontrol";
        printf("{\"text\": \" -- | -- \", \"tooltip\": \"%s\", \"class\": \"offline\"}\n", reason);
    } else {
        const char *cls = "balanced";
        if (game_vol > chat_vol)
            cls = "game-focus";
        else if (chat_vol > game_vol)
            cls = "chat-focus";

        printf("{\"text\": \" %d%% | %d%% \", "
               "\"tooltip\": \"ChatMix Balance\\nGame: %d%% | Chat: %d%%\\n"
               "Scroll: adjust mix • Left-click: reset 100%% • Right-click: pavucontrol\", "
               "\"class\": \"%s\"}\n",
               game_vol, chat_vol, game_vol, chat_vol, cls);
    }
    fflush(stdout);
}

static void sink_info_cb(pa_context *c, const pa_sink_info *i, int eol, void *userdata) {
    (void)c;
    const char *target = (const char *)userdata;

    if (eol < 0) {
        if (strcmp(target, "Game") == 0) {
            game_vol = -1;
            game_idx = PA_INVALID_INDEX;
        } else {
            chat_vol = -1;
            chat_idx = PA_INVALID_INDEX;
        }
        if (--pending_queries <= 0) {
            pending_queries = 0;
            emit_if_changed();
        }
        return;
    }

    if (eol > 0 || !i) {
        if (--pending_queries <= 0) {
            pending_queries = 0;
            emit_if_changed();
        }
        return;
    }

    int pct = (int)lround((double)pa_cvolume_avg(&i->volume) * 100.0 / (double)PA_VOLUME_NORM);
    if (strcmp(i->name, "Game") == 0) {
        game_vol = pct;
        game_idx = i->index;
    } else if (strcmp(i->name, "Chat") == 0) {
        chat_vol = pct;
        chat_idx = i->index;
    }
}

static void query_sink(pa_context *c, const char *name) {
    pa_operation *op = pa_context_get_sink_info_by_name(c, name, sink_info_cb, (void *)name);
    if (op) {
        pending_queries++;
        pa_operation_unref(op);
    }
}

static void subscribe_cb(pa_context *c, pa_subscription_event_type_t t, uint32_t idx, void *userdata) {
    (void)userdata;
    pa_subscription_event_type_t facility = t & PA_SUBSCRIPTION_EVENT_FACILITY_MASK;
    pa_subscription_event_type_t type = t & PA_SUBSCRIPTION_EVENT_TYPE_MASK;
    if (facility != PA_SUBSCRIPTION_EVENT_SINK)
        return;

    if (type == PA_SUBSCRIPTION_EVENT_REMOVE) {
        if (idx == game_idx) {
            game_vol = -1;
            game_idx = PA_INVALID_INDEX;
            emit_if_changed();
        } else if (idx == chat_idx) {
            chat_vol = -1;
            chat_idx = PA_INVALID_INDEX;
            emit_if_changed();
        }
        return;
    }

    if (idx == game_idx) {
        query_sink(c, "Game");
    } else if (idx == chat_idx) {
        query_sink(c, "Chat");
    } else if (game_idx == PA_INVALID_INDEX || chat_idx == PA_INVALID_INDEX) {
        if (game_idx == PA_INVALID_INDEX)
            query_sink(c, "Game");
        if (chat_idx == PA_INVALID_INDEX)
            query_sink(c, "Chat");
    }
}

static void timer_cb(pa_mainloop_api *api, pa_time_event *e, const struct timeval *tv, void *userdata) {
    (void)tv;
    (void)userdata;
    headset_online = check_headset_online();
    emit_if_changed();

    struct timeval next;
    pa_gettimeofday(&next);
    pa_timeval_add(&next, 1000000); /* 1s */
    api->time_restart(e, &next);
}

static void state_cb(pa_context *c, void *userdata) {
    pa_mainloop *ml = (pa_mainloop *)userdata;
    switch (pa_context_get_state(c)) {
        case PA_CONTEXT_READY:
            headset_online = check_headset_online();
            pa_context_set_subscribe_callback(c, subscribe_cb, NULL);
            pa_operation_unref(pa_context_subscribe(c, PA_SUBSCRIPTION_MASK_SINK, NULL, NULL));
            query_sink(c, "Game");
            query_sink(c, "Chat");
            break;
        case PA_CONTEXT_FAILED:
        case PA_CONTEXT_TERMINATED:
            pa_mainloop_quit(ml, 1);
            break;
        default:
            break;
    }
}

int main(void) {
    for (;;) {
        game_vol = -1;
        chat_vol = -1;
        headset_online = check_headset_online();
        last_game = -2;
        last_chat = -2;
        last_online = -2;
        game_idx = PA_INVALID_INDEX;
        chat_idx = PA_INVALID_INDEX;
        pending_queries = 0;

        pa_mainloop *ml = pa_mainloop_new();
        pa_mainloop_api *api = pa_mainloop_get_api(ml);
        pa_context *ctx = pa_context_new(api, "waybar-chatmix");

        struct timeval next;
        pa_gettimeofday(&next);
        pa_timeval_add(&next, 1000000);
        pa_time_event *te = api->time_new(api, &next, timer_cb, NULL);

        pa_context_set_state_callback(ctx, state_cb, ml);
        if (pa_context_connect(ctx, NULL, PA_CONTEXT_NOFLAGS, NULL) >= 0) {
            int ret = 0;
            pa_mainloop_run(ml, &ret);
        }

        if (te)
            api->time_free(te);
        pa_context_unref(ctx);
        pa_mainloop_free(ml);
        sleep(1);
    }
    return 0;
}
