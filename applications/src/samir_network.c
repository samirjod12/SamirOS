#include "samir_common.h"

typedef struct {
    GtkWidget *ssid_entry;
    GtkWidget *pass_entry;
    GtkWidget *scan_view;
    GtkWidget *status_label;
} NetApp;

static void refresh_scan(GtkButton *btn, gpointer data) {
    (void)btn;
    NetApp *app = (NetApp *)data;
    char out[4096];
    samir_run_cmd("nmcli -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan yes 2>&1", out, sizeof(out));
    GtkTextBuffer *buf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->scan_view));
    gtk_text_buffer_set_text(buf, out[0] ? out : "No Wi-Fi adapters detected.", -1);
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

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    NetApp app = {0};
    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(win), "Samir Network");
    gtk_window_set_default_size(GTK_WINDOW(win), 560, 400);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 14);
    gtk_container_add(GTK_CONTAINER(win), vbox);

    GtkWidget *scan_btn = gtk_button_new_with_label("Scan Wi-Fi Networks");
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
    GtkWidget *conn_btn = gtk_button_new_with_label("Connect");

    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("SSID"), 0, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.ssid_entry, 1, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("Password"), 0, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.pass_entry, 1, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), conn_btn, 2, 1, 1, 1);

    app.status_label = gtk_label_new("NetworkManager active.");
    g_signal_connect(scan_btn, "clicked", G_CALLBACK(refresh_scan), &app);
    g_signal_connect(conn_btn, "clicked", G_CALLBACK(connect_wifi), &app);

    gtk_box_pack_start(GTK_BOX(vbox), scan_btn, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), scr, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), grid, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), app.status_label, FALSE, FALSE, 0);

    refresh_scan(NULL, &app);
    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
