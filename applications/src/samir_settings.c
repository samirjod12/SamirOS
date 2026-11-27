#include "samir_common.h"
#include <sys/stat.h>

typedef struct {
    GtkWidget *res_combo;
    GtkWidget *kbd_combo;
    GtkWidget *mouse_scale;
    GtkWidget *vol_scale;
    GtkWidget *bright_scale;
    GtkWidget *dpms_combo;
    GtkWidget *tz_combo;
    GtkWidget *lang_combo;
    GtkWidget *wp_entry;
    GtkWidget *wifi_switch;
    GtkWidget *bt_switch;
    GtkWidget *status_label;
    GtkWidget *startup_text;
    GtkWidget *update_view;
} SettingsApp;

static void save_apply_script(const char *res, const char *kbd, double mouse_accel, const char *dpms_sec, const char *wp) {
    const char *home = g_get_home_dir();
    char dir[512], path[1024];
    snprintf(dir, sizeof(dir), "%s/.config/samiros", home);
    g_mkdir_with_parents(dir, 0755);

    snprintf(path, sizeof(path), "%s/wallpaper", dir);
    FILE *wf = fopen(path, "w");
    if (wf) {
        fprintf(wf, "%s\n", (wp && wp[0]) ? wp : "SOLID_OLED");
        fclose(wf);
    }

    snprintf(path, sizeof(path), "%s/apply-settings.sh", dir);
    FILE *f = fopen(path, "w");
    if (f) {
        fprintf(f, "#!/bin/sh\n");
        if (res && strcmp(res, "Auto") != 0)
            fprintf(f, "OUT=$(xrandr | awk '/ connected/{print $1; exit}'); [ -n \"$OUT\" ] && xrandr --output \"$OUT\" --mode %s 2>/dev/null || true\n", res);
        if (kbd && kbd[0])
            fprintf(f, "setxkbmap %s 2>/dev/null || true\n", kbd);
        fprintf(f, "xset m %.0f/1 0 2>/dev/null || true\n", mouse_accel);
        if (dpms_sec && atoi(dpms_sec) > 0)
            fprintf(f, "xset s %s; xset dpms %s %s %s 2>/dev/null || true\n", dpms_sec, dpms_sec, dpms_sec, dpms_sec);
        else
            fprintf(f, "xset s off -dpms 2>/dev/null || true\n");
        fclose(f);
        chmod(path, 0755);
    }
}

static void on_apply_clicked(GtkButton *btn, gpointer user_data) {
    (void)btn;
    SettingsApp *app = (SettingsApp *)user_data;
    const char *res = gtk_combo_box_text_get_active_text(GTK_COMBO_BOX_TEXT(app->res_combo));
    const char *kbd = gtk_combo_box_text_get_active_text(GTK_COMBO_BOX_TEXT(app->kbd_combo));
    double mouse = gtk_range_get_value(GTK_RANGE(app->mouse_scale));
    int vol = (int)gtk_range_get_value(GTK_RANGE(app->vol_scale));
    int bright = (int)gtk_range_get_value(GTK_RANGE(app->bright_scale));
    const char *dpms = gtk_combo_box_text_get_active_text(GTK_COMBO_BOX_TEXT(app->dpms_combo));
    const char *tz = gtk_combo_box_text_get_active_text(GTK_COMBO_BOX_TEXT(app->tz_combo));
    const char *lang = gtk_combo_box_text_get_active_text(GTK_COMBO_BOX_TEXT(app->lang_combo));
    const char *wp = gtk_entry_get_text(GTK_ENTRY(app->wp_entry));

    char cmd[1024];
    if (res && strcmp(res, "Auto") != 0) {
        snprintf(cmd, sizeof(cmd), "OUT=$(xrandr | awk '/ connected/{print $1; exit}'); [ -n \"$OUT\" ] && xrandr --output \"$OUT\" --mode %s 2>/dev/null || true", res);
        samir_run_cmd(cmd, NULL, 0);
    }
    if (kbd) {
        snprintf(cmd, sizeof(cmd), "setxkbmap %s 2>/dev/null || true", kbd);
        samir_run_cmd(cmd, NULL, 0);
    }
    snprintf(cmd, sizeof(cmd), "xset m %.0f/1 0 2>/dev/null || true", mouse);
    samir_run_cmd(cmd, NULL, 0);

    snprintf(cmd, sizeof(cmd), "pactl set-sink-volume @DEFAULT_SINK@ %d%% 2>/dev/null || amixer set Master %d%% 2>/dev/null || true", vol, vol);
    samir_run_cmd(cmd, NULL, 0);

    snprintf(cmd, sizeof(cmd), "brightnessctl set %d%% 2>/dev/null || true", bright);
    samir_run_cmd(cmd, NULL, 0);

    if (dpms && atoi(dpms) > 0) {
        snprintf(cmd, sizeof(cmd), "xset s %s && xset dpms %s %s %s 2>/dev/null || true", dpms, dpms, dpms, dpms);
        samir_run_cmd(cmd, NULL, 0);
    }

    if (wp && strcmp(wp, "SOLID_OLED") != 0 && wp[0] == '/') {
        snprintf(cmd, sizeof(cmd), "feh --bg-fill '%s' 2>/dev/null || xsetroot -solid '#000000'", wp);
        samir_run_cmd(cmd, NULL, 0);
    } else {
        samir_run_cmd("xsetroot -solid '#000000'", NULL, 0);
    }

    if (tz && tz[0]) {
        snprintf(cmd, sizeof(cmd), "doas ln -sf /usr/share/zoneinfo/%s /etc/localtime 2>/dev/null || true", tz);
        samir_run_cmd(cmd, NULL, 0);
    }

    if (lang && lang[0]) {
        const char *home = g_get_home_dir();
        char lpath[512];
        snprintf(lpath, sizeof(lpath), "%s/.config/samiros/locale.conf", home);
        FILE *lf = fopen(lpath, "w");
        if (lf) { fprintf(lf, "LANG=%s\n", lang); fclose(lf); }
    }

    gboolean wifi_on = gtk_switch_get_active(GTK_SWITCH(app->wifi_switch));
    samir_run_cmd(wifi_on ? "rfkill unblock wifi 2>/dev/null || true; nmcli radio wifi on 2>/dev/null || true" : "nmcli radio wifi off 2>/dev/null || true", NULL, 0);

    gboolean bt_on = gtk_switch_get_active(GTK_SWITCH(app->bt_switch));
    samir_run_cmd(bt_on ? "rfkill unblock bluetooth 2>/dev/null || true; bluetoothctl power on 2>/dev/null || true" : "bluetoothctl power off 2>/dev/null || true", NULL, 0);

    save_apply_script(res, kbd, mouse, dpms, wp);
    gtk_label_set_text(GTK_LABEL(app->status_label), "System settings applied and saved.");
}

static void on_run_updates(GtkButton *btn, gpointer user_data) {
    (void)btn;
    SettingsApp *app = (SettingsApp *)user_data;
    char out[8192];
    samir_run_cmd("doas apk update && doas apk upgrade 2>&1", out, sizeof(out));
    GtkTextBuffer *buf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->update_view));
    gtk_text_buffer_set_text(buf, out[0] ? out : "No output from apk.", -1);
}

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    SettingsApp app = {0};
    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(win), "Samir Settings");
    gtk_window_set_default_size(GTK_WINDOW(win), 680, 500);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 14);
    gtk_container_add(GTK_CONTAINER(win), vbox);

    GtkWidget *nb = gtk_notebook_new();
    gtk_box_pack_start(GTK_BOX(vbox), nb, TRUE, TRUE, 0);

    /* Tab 1: Display, Wallpaper, Input */
    GtkWidget *grid1 = gtk_grid_new();
    gtk_grid_set_row_spacing(GTK_GRID(grid1), 10);
    gtk_grid_set_column_spacing(GTK_GRID(grid1), 14);
    gtk_container_set_border_width(GTK_CONTAINER(grid1), 14);

    app.res_combo = gtk_combo_box_text_new();
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.res_combo), "Auto");
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.res_combo), "1366x768");
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.res_combo), "1280x720");
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.res_combo), "1024x768");
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.res_combo), "1920x1080");
    gtk_combo_box_set_active(GTK_COMBO_BOX(app.res_combo), 0);

    app.kbd_combo = gtk_combo_box_text_new();
    const char *kbds[] = {"us", "gb", "de", "fr", "es", "in", NULL};
    for (int i = 0; kbds[i]; i++) gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.kbd_combo), kbds[i]);
    gtk_combo_box_set_active(GTK_COMBO_BOX(app.kbd_combo), 0);

    app.mouse_scale = gtk_scale_new_with_range(GTK_ORIENTATION_HORIZONTAL, 1.0, 5.0, 1.0);
    gtk_range_set_value(GTK_RANGE(app.mouse_scale), 1.0);
    gtk_widget_set_hexpand(app.mouse_scale, TRUE);

    app.wp_entry = gtk_entry_new();
    char cur_wp[512] = "/usr/share/samiros/branding/wallpaper.jpg";
    {
        char wpath[512];
        snprintf(wpath, sizeof(wpath), "%s/.config/samiros/wallpaper", g_get_home_dir());
        FILE *wf = fopen(wpath, "r");
        if (wf) {
            if (fgets(cur_wp, sizeof(cur_wp), wf)) {
                size_t len = strlen(cur_wp);
                if (len > 0 && cur_wp[len - 1] == '\n') cur_wp[len - 1] = '\0';
            }
            fclose(wf);
        }
    }
    gtk_entry_set_text(GTK_ENTRY(app.wp_entry), cur_wp);

    gtk_grid_attach(GTK_GRID(grid1), gtk_label_new("Display Resolution"), 0, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid1), app.res_combo, 1, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid1), gtk_label_new("Keyboard Layout"), 0, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid1), app.kbd_combo, 1, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid1), gtk_label_new("Mouse Sensitivity"), 0, 2, 1, 1);
    gtk_grid_attach(GTK_GRID(grid1), app.mouse_scale, 1, 2, 1, 1);
    gtk_grid_attach(GTK_GRID(grid1), gtk_label_new("Wallpaper (path or SOLID_OLED)"), 0, 3, 1, 1);
    gtk_grid_attach(GTK_GRID(grid1), app.wp_entry, 1, 3, 1, 1);
    gtk_notebook_append_page(GTK_NOTEBOOK(nb), grid1, gtk_label_new("Display & Input"));

    /* Tab 2: Connectivity, Audio, Power */
    GtkWidget *grid2 = gtk_grid_new();
    gtk_grid_set_row_spacing(GTK_GRID(grid2), 10);
    gtk_grid_set_column_spacing(GTK_GRID(grid2), 14);
    gtk_container_set_border_width(GTK_CONTAINER(grid2), 14);

    app.wifi_switch = gtk_switch_new();
    gtk_switch_set_active(GTK_SWITCH(app.wifi_switch), TRUE);
    app.bt_switch = gtk_switch_new();
    gtk_switch_set_active(GTK_SWITCH(app.bt_switch), TRUE);
    app.vol_scale = gtk_scale_new_with_range(GTK_ORIENTATION_HORIZONTAL, 0, 100, 5);
    gtk_range_set_value(GTK_RANGE(app.vol_scale), 80);
    gtk_widget_set_hexpand(app.vol_scale, TRUE);

    app.bright_scale = gtk_scale_new_with_range(GTK_ORIENTATION_HORIZONTAL, 10, 100, 5);
    gtk_range_set_value(GTK_RANGE(app.bright_scale), 80);

    app.dpms_combo = gtk_combo_box_text_new();
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.dpms_combo), "300");
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.dpms_combo), "600");
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.dpms_combo), "900");
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.dpms_combo), "0");
    gtk_combo_box_set_active(GTK_COMBO_BOX(app.dpms_combo), 1);

    gtk_grid_attach(GTK_GRID(grid2), gtk_label_new("Wi-Fi Radio"), 0, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), app.wifi_switch, 1, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), gtk_label_new("Bluetooth Radio"), 0, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), app.bt_switch, 1, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), gtk_label_new("Master Volume (%)"), 0, 2, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), app.vol_scale, 1, 2, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), gtk_label_new("Display Brightness (%)"), 0, 3, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), app.bright_scale, 1, 3, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), gtk_label_new("Screen Sleep (sec, 0=off)"), 0, 4, 1, 1);
    gtk_grid_attach(GTK_GRID(grid2), app.dpms_combo, 1, 4, 1, 1);
    gtk_notebook_append_page(GTK_NOTEBOOK(nb), grid2, gtk_label_new("Audio, Radio & Power"));

    /* Tab 3: Time, Language & Startup */
    GtkWidget *grid3 = gtk_grid_new();
    gtk_grid_set_row_spacing(GTK_GRID(grid3), 10);
    gtk_grid_set_column_spacing(GTK_GRID(grid3), 14);
    gtk_container_set_border_width(GTK_CONTAINER(grid3), 14);

    app.tz_combo = gtk_combo_box_text_new();
    const char *tzs[] = {"UTC", "America/New_York", "America/Los_Angeles", "Europe/London", "Asia/Kolkata", "Asia/Tokyo", NULL};
    for (int i = 0; tzs[i]; i++) gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.tz_combo), tzs[i]);
    gtk_combo_box_set_active(GTK_COMBO_BOX(app.tz_combo), 0);

    app.lang_combo = gtk_combo_box_text_new();
    const char *langs[] = {"en_US.UTF-8", "en_GB.UTF-8", "de_DE.UTF-8", "fr_FR.UTF-8", "es_ES.UTF-8", NULL};
    for (int i = 0; langs[i]; i++) gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.lang_combo), langs[i]);
    gtk_combo_box_set_active(GTK_COMBO_BOX(app.lang_combo), 0);

    char autostart_list[2048];
    samir_run_cmd("ls -1 ~/.config/autostart/*.desktop 2>/dev/null || echo 'No user startup applications enabled.'", autostart_list, sizeof(autostart_list));
    app.startup_text = gtk_label_new(autostart_list);

    gtk_grid_attach(GTK_GRID(grid3), gtk_label_new("Timezone"), 0, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid3), app.tz_combo, 1, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid3), gtk_label_new("System Language"), 0, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid3), app.lang_combo, 1, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid3), gtk_label_new("Startup Applications (~/.config/autostart)"), 0, 2, 1, 1);
    gtk_grid_attach(GTK_GRID(grid3), app.startup_text, 1, 2, 1, 1);
    gtk_notebook_append_page(GTK_NOTEBOOK(nb), grid3, gtk_label_new("Time, Locale & Startup"));

    /* Tab 4: System Updates */
    GtkWidget *box4 = gtk_box_new(GTK_ORIENTATION_VERTICAL, 8);
    gtk_container_set_border_width(GTK_CONTAINER(box4), 14);
    GtkWidget *upd_btn = gtk_button_new_with_label("Check & Install System Updates (apk upgrade)");
    app.update_view = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(app.update_view), FALSE);
    GtkWidget *scr = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(scr), app.update_view);
    g_signal_connect(upd_btn, "clicked", G_CALLBACK(on_run_updates), &app);
    gtk_box_pack_start(GTK_BOX(box4), upd_btn, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(box4), scr, TRUE, TRUE, 0);
    gtk_notebook_append_page(GTK_NOTEBOOK(nb), box4, gtk_label_new("Updates"));

    /* Footer */
    GtkWidget *hbox = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 10);
    app.status_label = gtk_label_new("Ready.");
    GtkWidget *apply_btn = gtk_button_new_with_label("Apply Settings");
    g_signal_connect(apply_btn, "clicked", G_CALLBACK(on_apply_clicked), &app);
    gtk_box_pack_start(GTK_BOX(hbox), app.status_label, TRUE, TRUE, 0);
    gtk_box_pack_end(GTK_BOX(hbox), apply_btn, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), hbox, FALSE, FALSE, 0);

    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
