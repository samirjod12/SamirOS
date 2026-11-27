#include "samir_common.h"

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(win), "About SamirOS");
    gtk_window_set_default_size(GTK_WINDOW(win), 460, 320);
    gtk_window_set_position(GTK_WINDOW(win), GTK_WIN_POS_CENTER);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 12);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 20);
    gtk_container_add(GTK_CONTAINER(win), vbox);

    if (g_file_test("/usr/share/samiros/branding/about-logo.png", G_FILE_TEST_EXISTS)) {
        GtkWidget *img = gtk_image_new_from_file("/usr/share/samiros/branding/about-logo.png");
        gtk_box_pack_start(GTK_BOX(vbox), img, FALSE, FALSE, 4);
    }

    char rel[512], kern[256], cpu[256], mem[256], info[2048];
    samir_run_cmd("cat /etc/samiros-release 2>/dev/null || echo 'SamirOS'", rel, sizeof(rel));
    samir_run_cmd("uname -srm", kern, sizeof(kern));
    samir_run_cmd("awk -F: '/model name/{print $2; exit}' /proc/cpuinfo", cpu, sizeof(cpu));
    samir_run_cmd("awk '/MemTotal/{printf \"%d MB\", $2/1024}' /proc/meminfo", mem, sizeof(mem));

    snprintf(info, sizeof(info),
             "%s\nKernel: %sCPU: %sMemory: %s\nDesktop: Openbox + tint2 + SamirOS-Mono",
             rel, kern, cpu[0] ? cpu : " x86_64\n", mem[0] ? mem : "Unknown");

    GtkWidget *lbl = gtk_label_new(info);
    gtk_label_set_justify(GTK_LABEL(lbl), GTK_JUSTIFY_LEFT);
    gtk_box_pack_start(GTK_BOX(vbox), lbl, TRUE, TRUE, 0);

    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
