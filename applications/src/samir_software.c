#include "samir_common.h"

typedef struct {
    GtkWidget *pkg_entry;
    GtkWidget *out_view;
} SoftwareApp;

static void run_apk_action(const char *action, SoftwareApp *app) {
    const char *pkg = gtk_entry_get_text(GTK_ENTRY(app->pkg_entry));
    char cmd[512], out[8192];
    if (strcmp(action, "upgrade") == 0) {
        snprintf(cmd, sizeof(cmd), "doas apk update && doas apk upgrade 2>&1");
    } else if (!pkg || !pkg[0]) {
        GtkTextBuffer *buf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->out_view));
        gtk_text_buffer_set_text(buf, "Enter a package name first.", -1);
        return;
    } else if (strcmp(action, "search") == 0) {
        snprintf(cmd, sizeof(cmd), "apk search -v '%s' | head -n 40 2>&1", pkg);
    } else if (strcmp(action, "add") == 0) {
        snprintf(cmd, sizeof(cmd), "doas apk add '%s' 2>&1", pkg);
    } else {
        snprintf(cmd, sizeof(cmd), "doas apk del '%s' 2>&1", pkg);
    }
    samir_run_cmd(cmd, out, sizeof(out));
    GtkTextBuffer *buf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->out_view));
    gtk_text_buffer_set_text(buf, out[0] ? out : "Done.", -1);
}

static void on_search(GtkButton *b, gpointer d) { (void)b; run_apk_action("search", d); }
static void on_install(GtkButton *b, gpointer d) { (void)b; run_apk_action("add", d); }
static void on_remove(GtkButton *b, gpointer d) { (void)b; run_apk_action("del", d); }
static void on_upgrade(GtkButton *b, gpointer d) { (void)b; run_apk_action("upgrade", d); }

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    SoftwareApp app = {0};
    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(win), "Samir Software");
    gtk_window_set_default_size(GTK_WINDOW(win), 620, 420);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 14);
    gtk_container_add(GTK_CONTAINER(win), vbox);

    GtkWidget *hbox = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
    app.pkg_entry = gtk_entry_new();
    gtk_entry_set_placeholder_text(GTK_ENTRY(app.pkg_entry), "Package name (e.g. htop, mpv, nano)...");
    GtkWidget *b_search = gtk_button_new_with_label("Search");
    GtkWidget *b_inst = gtk_button_new_with_label("Install");
    GtkWidget *b_rem = gtk_button_new_with_label("Remove");
    GtkWidget *b_upd = gtk_button_new_with_label("Upgrade All");

    g_signal_connect(b_search, "clicked", G_CALLBACK(on_search), &app);
    g_signal_connect(b_inst, "clicked", G_CALLBACK(on_install), &app);
    g_signal_connect(b_rem, "clicked", G_CALLBACK(on_remove), &app);
    g_signal_connect(b_upd, "clicked", G_CALLBACK(on_upgrade), &app);

    gtk_box_pack_start(GTK_BOX(hbox), app.pkg_entry, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(hbox), b_search, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(hbox), b_inst, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(hbox), b_rem, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(hbox), b_upd, FALSE, FALSE, 0);

    app.out_view = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(app.out_view), FALSE);
    gtk_text_view_set_monospace(GTK_TEXT_VIEW(app.out_view), TRUE);
    GtkWidget *scr = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(scr), app.out_view);

    gtk_box_pack_start(GTK_BOX(vbox), hbox, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), scr, TRUE, TRUE, 0);

    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
