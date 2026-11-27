#include "samir_common.h"

static void do_shutdown(GtkButton *b, gpointer d) { (void)b; (void)d; samir_run_cmd("doas /sbin/poweroff", NULL, 0); }
static void do_restart(GtkButton *b, gpointer d) { (void)b; (void)d; samir_run_cmd("doas /sbin/reboot", NULL, 0); }
static void do_lock(GtkButton *b, gpointer d) { (void)b; (void)d; samir_run_cmd("dm-tool lock", NULL, 0); gtk_main_quit(); }
static void do_logout(GtkButton *b, gpointer d) { (void)b; (void)d; samir_run_cmd("openbox --exit", NULL, 0); gtk_main_quit(); }

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(win), "SamirOS Power");
    gtk_window_set_default_size(GTK_WINDOW(win), 320, 200);
    gtk_window_set_position(GTK_WINDOW(win), GTK_WIN_POS_CENTER);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 18);
    gtk_container_add(GTK_CONTAINER(win), vbox);

    GtkWidget *b1 = gtk_button_new_with_label("Shutdown");
    GtkWidget *b2 = gtk_button_new_with_label("Restart");
    GtkWidget *b3 = gtk_button_new_with_label("Lock Screen");
    GtkWidget *b4 = gtk_button_new_with_label("Log Out");

    g_signal_connect(b1, "clicked", G_CALLBACK(do_shutdown), NULL);
    g_signal_connect(b2, "clicked", G_CALLBACK(do_restart), NULL);
    g_signal_connect(b3, "clicked", G_CALLBACK(do_lock), NULL);
    g_signal_connect(b4, "clicked", G_CALLBACK(do_logout), NULL);

    gtk_box_pack_start(GTK_BOX(vbox), b1, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), b2, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), b3, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), b4, FALSE, FALSE, 0);

    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
