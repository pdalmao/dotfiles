#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>
#include <string.h>
#include <wayland-client-core.h>

struct wl_output;

typedef void (*wl_output_geometry_fn)(
    void *data,
    struct wl_output *wl_output,
    int32_t x,
    int32_t y,
    int32_t physical_width,
    int32_t physical_height,
    int32_t subpixel,
    const char *make,
    const char *model,
    int32_t transform
);

static wl_output_geometry_fn orig_geometry = NULL;
static void *wrapped_listener[16];

static void wrapped_geometry(
    void *data,
    struct wl_output *wl_output,
    int32_t x,
    int32_t y,
    int32_t physical_width,
    int32_t physical_height,
    int32_t subpixel,
    const char *make,
    const char *model,
    int32_t transform
) {
    (void)transform;
    if (orig_geometry) {
        /* Pass transform = 0 (WL_OUTPUT_TRANSFORM_NORMAL) because Hyprland 0.56.2+
         * zwlr_screencopy_frame_v1 already delivers transformed output buffers. */
        orig_geometry(data, wl_output, x, y, physical_width, physical_height, subpixel, make, model, 0);
    }
}

int wl_proxy_add_listener(struct wl_proxy *proxy, void (**implementation)(void), void *data) {
    static int (*real_wl_proxy_add_listener)(struct wl_proxy *, void (**)(void), void *) = NULL;
    if (!real_wl_proxy_add_listener) {
        real_wl_proxy_add_listener = dlsym(RTLD_NEXT, "wl_proxy_add_listener");
    }

    const char *cls = wl_proxy_get_class(proxy);
    if (cls && strcmp(cls, "wl_output") == 0 && implementation && implementation[0]) {
        orig_geometry = (wl_output_geometry_fn)implementation[0];
        memcpy(wrapped_listener, implementation, sizeof(void *) * 6);
        wrapped_listener[0] = (void *)wrapped_geometry;
        return real_wl_proxy_add_listener(proxy, (void (**)(void))wrapped_listener, data);
    }

    return real_wl_proxy_add_listener(proxy, implementation, data);
}
