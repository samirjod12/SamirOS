#include "samir_common.h"

typedef struct {
    GtkWidget *ssid_entry;
    GtkWidget *pass_entry;
    GtkWidget *scan_view;
    GtkWidget *bt_mac_entry;
    GtkWidget *bt_view;
    GtkWidget *status_label;
} NetApp;

static void refresh_scan(GtkButton *btn, gpointer data) {
    (void)btn;
    NetApp *app = (NetApp *)data;
    char out[4096];
    samir_run_cmd("rfkill unblock wifi 2>/dev/null || true; nmcli radio wifi on 2>/dev/null || true; nmcli -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan yes 2>&1", out, sizeof(out));
    GtkTextBuffer *buf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->scan_view));
    gtk_text_buffer_set_text(buf, out[0] ? out : "No Wi-Fi adapters detected (check Ethernet or USB Wi-Fi).", -1);
}

static void connect_wifi(GtkButton *btn, gpointer data) {
    (void)btn;
    NetApp *app = (NetApp *)data;
    const char *ssid = gtk_entry_get_text(GTK_ENTRY(app->ssid_entry));
    const char *pass = gtk_entry_get_text(GTK_ENTRY(app->pass_entry));
    if (!ssid || !ssid[0]) {
        gtk_label_set_text(GTK_LABEL(app->status_label), "Enter an SSID first.");
        return;
    }
    char cmd[512], out[1024];
    if (pass && pass[0])
        snprintf(cmd, sizeof(cmd), "nmcli dev wifi connect '%s' password '%s' 2>&1", ssid, pass);
    else
        snprintf(cmd, sizeof(cmd), "nmcli dev wifi connect '%s' 2>&1", ssid);
    samir_run_cmd(cmd, out, sizeof(out));
    gtk_label_set_text(GTK_LABEL(app->status_label), out[0] ? out : "Connection attempted.");
}

static void refresh_bt(GtkButton *btn, gpointer data) {
    (void)btn;
    NetApp *app = (NetApp *)data;
    char out[4096];
    samir_run_cmd("rfkill unblock bluetooth 2>/dev/null || true; bluetoothctl power on 2>/dev/null || true; bluetoothctl --timeout 5 scan on >/dev/null 2>&1 || true; bluetoothctl devices 2>&1", out, sizeof(out));
    GtkTextBuffer *buf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->bt_view));
    gtk_text_buffer_set_text(buf, out[0] ? out : "No Bluetooth devices found or controller unavailable.", -1);
}

static void connect_bt(GtkButton *btn, gpointer data) {
    (void)btn;
    NetApp *app = (NetApp *)data;
    const char *mac = gtk_entry_get_text(GTK_ENTRY(app->bt_mac_entry));
    if (!mac || !mac[0]) {
        gtk_label_set_text(GTK_LABEL(app->status_label), "Enter Bluetooth MAC address (e.g. AA:BB:CC:DD:EE:FF).");
        return;
    }
    char cmd[512], out[1024];
    snprintf(cmd, sizeof(cmd), "bluetoothctl trust '%s' 2>&1; bluetoothctl pair '%s' 2>&1; bluetoothctl connect '%s' 2>&1", mac, mac, mac);
    samir_run_cmd(cmd, out, sizeof(out));
    gtk_label_set_text(GTK_LABEL(app->status_label), out[0] ? out : "Bluetooth pair/connect attempted.");
}

static void open_blueman(GtkButton *btn, gpointer data) {
    (void)btn;
    (void)data;
    samir_run_cmd("blueman-manager >/dev/null 2>&1 &", NULL, 0);
}

static void open_nmtui(GtkButton *btn, gpointer data) {
    (void)btn;
    (void)data;
    samir_run_cmd("lxterminal -e nmtui >/dev/null 2>&1 &", NULL, 0);
}

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    NetApp app = {0};
    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(win), "Samir Network & Bluetooth");
    gtk_window_set_default_size(GTK_WINDOW(win), 620, 460);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 14);
    gtk_container_add(GTK_CONTAINER(win), vbox);

    GtkWidget *nb = gtk_notebook_new();
    gtk_box_pack_start(GTK_BOX(vbox), nb, TRUE, TRUE, 0);

    /* Tab 1: Wi-Fi & Ethernet */
    GtkWidget *wifi_box = gtk_box_new(GTK_ORIENTATION_VERTICAL, 8);
    gtk_container_set_border_width(GTK_CONTAINER(wifi_box), 10);

    GtkWidget *wifi_top = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
    GtkWidget *scan_btn = gtk_button_new_with_label("Scan Wi-Fi Networks");
    GtkWidget *nmtui_btn = gtk_button_new_with_label("Advanced (nmtui)");
    gtk_box_pack_start(GTK_BOX(wifi_top), scan_btn, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(wifi_top), nmtui_btn, FALSE, FALSE, 0);

    app.scan_view = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(app.scan_view), FALSE);
    gtk_text_view_set_monospace(GTK_TEXT_VIEW(app.scan_view), TRUE);
    GtkWidget *scr = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(scr), app.scan_view);

    GtkWidget *grid = gtk_grid_new();
    gtk_grid_set_row_spacing(GTK_GRID(grid), 8);
    gtk_grid_set_column_spacing(GTK_GRID(grid), 10);
    app.ssid_entry = gtk_entry_new();
    app.pass_entry = gtk_entry_new();
    gtk_entry_set_visibility(GTK_ENTRY(app.pass_entry), FALSE);
    GtkWidget *conn_btn = gtk_button_new_with_label("Connect Wi-Fi");

    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("SSID"), 0, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.ssid_entry, 1, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("Password"), 0, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.pass_entry, 1, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), conn_btn, 2, 1, 1, 1);

    g_signal_connect(scan_btn, "clicked", G_CALLBACK(refresh_scan), &app);
    g_signal_connect(nmtui_btn, "clicked", G_CALLBACK(open_nmtui), NULL);
    g_signal_connect(conn_btn, "clicked", G_CALLBACK(connect_wifi), &app);

    gtk_box_pack_start(GTK_BOX(wifi_box), wifi_top, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(wifi_box), scr, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(wifi_box), grid, FALSE, FALSE, 0);
    gtk_notebook_append_page(GTK_NOTEBOOK(nb), wifi_box, gtk_label_new("Wi-Fi & Ethernet"));

    /* Tab 2: Bluetooth */
    GtkWidget *bt_box = gtk_box_new(GTK_ORIENTATION_VERTICAL, 8);
    gtk_container_set_border_width(GTK_CONTAINER(bt_box), 10);

    GtkWidget *bt_top = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
    GtkWidget *bt_scan_btn = gtk_button_new_with_label("Scan Bluetooth (5s)");
    GtkWidget *blueman_btn = gtk_button_new_with_label("Open Blueman Manager");
    gtk_box_pack_start(GTK_BOX(bt_top), bt_scan_btn, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(bt_top), blueman_btn, FALSE, FALSE, 0);

    app.bt_view = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(app.bt_view), FALSE);
    gtk_text_view_set_monospace(GTK_TEXT_VIEW(app.bt_view), TRUE);
    GtkWidget *bt_scr = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(bt_scr), app.bt_view);

    GtkWidget *bt_grid = gtk_grid_new();
    gtk_grid_set_row_spacing(GTK_GRID(bt_grid), 8);
    gtk_grid_set_column_spacing(GTK_GRID(bt_grid), 10);
    app.bt_mac_entry = gtk_entry_new();
    gtk_entry_set_placeholder_text(GTK_ENTRY(app.bt_mac_entry), "AA:BB:CC:DD:EE:FF");
    GtkWidget *bt_conn_btn = gtk_button_new_with_label("Pair & Connect");
    gtk_grid_attach(GTK_GRID(bt_grid), gtk_label_new("Device MAC"), 0, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(bt_grid), app.bt_mac_entry, 1, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(bt_grid), bt_conn_btn, 2, 0, 1, 1);

    g_signal_connect(bt_scan_btn, "clicked", G_CALLBACK(refresh_bt), &app);
    g_signal_connect(blueman_btn, "clicked", G_CALLBACK(open_blueman), NULL);
    g_signal_connect(bt_conn_btn, "clicked", G_CALLBACK(connect_bt), &app);

    gtk_box_pack_start(GTK_BOX(bt_box), bt_top, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(bt_box), bt_scr, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(bt_box), bt_grid, FALSE, FALSE, 0);
    gtk_notebook_append_page(GTK_NOTEBOOK(nb), bt_box, gtk_label_new("Bluetooth"));

    app.status_label = gtk_label_new("NetworkManager & BlueZ ready.");
    gtk_box_pack_start(GTK_BOX(vbox), app.status_label, FALSE, FALSE, 0);

    refresh_scan(NULL, &app);
    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
