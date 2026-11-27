#ifndef SAMIR_COMMON_H
#define SAMIR_COMMON_H

#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include <gtk/gtk.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static inline void samir_apply_oled_css(void) {
    const char *css =
        "window, dialog { background-color: #000000; color: #ffffff; }"
        "headerbar { background-color: #000000; color: #ffffff; border-bottom: 1px solid #242424; }"
        "label { color: #e5e5e5; }"
        "label.title { color: #ffffff; font-weight: 700; font-size: 14px; }"
        "label.muted { color: #8c8c8c; font-size: 11px; }"
        "button { background-image: none; background-color: #0d0d0d; color: #ffffff; "
        "         border: 1px solid #2e2e2e; border-radius: 4px; padding: 6px 12px; }"
        "button:hover { background-color: #1a1a1a; border-color: #555555; }"
        "button:active { background-color: #262626; border-color: #ffffff; }"
        "button.danger { border-color: #662222; color: #ffcccc; }"
        "entry, combobox, textview, treeview { background-color: #080808; color: #ffffff; border: 1px solid #2e2e2e; }"
        "notebook > header { background-color: #000000; border-bottom: 1px solid #242424; }"
        "notebook > header tab { background-color: #000000; color: #999999; padding: 6px 10px; }"
        "notebook > header tab:checked { color: #ffffff; border-bottom: 2px solid #ffffff; }"
        "progressbar trough { background-color: #181818; border: 1px solid #2e2e2e; min-height: 8px; }"
        "progressbar progress { background-color: #ffffff; min-height: 8px; }"
        "separator { background-color: #222222; }";

    GtkCssProvider *provider = gtk_css_provider_new();
    gtk_css_provider_load_from_data(provider, css, -1, NULL);
    gtk_style_context_add_provider_for_screen(
        gdk_screen_get_default(),
        GTK_STYLE_PROVIDER(provider),
        GTK_STYLE_PROVIDER_PRIORITY_APPLICATION
    );
    g_object_unref(provider);
}

static inline void samir_run_cmd(const char *cmd, char *out, size_t out_sz) {
    if (out && out_sz > 0) out[0] = '\0';
    FILE *fp = popen(cmd, "r");
    if (!fp) return;
    if (out && out_sz > 0) {
        size_t total = 0;
        while (total + 1 < out_sz) {
            size_t n = fread(out + total, 1, out_sz - 1 - total, fp);
            if (n == 0) break;
            total += n;
        }
        out[total] = '\0';
    }
    pclose(fp);
}

#endif
