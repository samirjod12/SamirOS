#include "samir_common.h"

typedef struct {
    GtkWidget *win;
    GtkWidget *disk_combo;
    GtkWidget *user_entry;
    GtkWidget *pass_entry;
    GtkWidget *host_entry;
    GtkWidget *log_view;
} InstallerApp;

static void populate_disks(GtkComboBoxText *combo) {
    char out[2048];
    samir_run_cmd("lsblk -dnpo NAME,SIZE,MODEL | grep -v loop", out, sizeof(out));
    char *line = strtok(out, "\n");
    while (line) {
        gtk_combo_box_text_append_text(combo, line);
        line = strtok(NULL, "\n");
    }
    gtk_combo_box_set_active(GTK_COMBO_BOX(combo), 0);
}

static void on_install_clicked(GtkButton *btn, gpointer data) {
    (void)btn;
    InstallerApp *app = (InstallerApp *)data;
    const char *disk_line = gtk_combo_box_text_get_active_text(GTK_COMBO_BOX_TEXT(app->disk_combo));
    if (!disk_line || !disk_line[0]) return;

    char disk[128] = {0};
    sscanf(disk_line, "%127s", disk);

    /* Explicit destructive warning dialog before formatting/partitioning */
    GtkWidget *dlg = gtk_message_dialog_new(
        GTK_WINDOW(app->win),
        GTK_DIALOG_MODAL,
        GTK_MESSAGE_WARNING,
        GTK_BUTTONS_OK_CANCEL,
        "WARNING: All data and partitions on %s will be permanently erased and formatted.\n\nProceed with SamirOS installation?",
        disk
    );
    gint resp = gtk_dialog_run(GTK_DIALOG(dlg));
    gtk_widget_destroy(dlg);
    if (resp != GTK_RESPONSE_OK) return;

    const char *user = gtk_entry_get_text(GTK_ENTRY(app->user_entry));
    const char *pass = gtk_entry_get_text(GTK_ENTRY(app->pass_entry));
    const char *host = gtk_entry_get_text(GTK_ENTRY(app->host_entry));

    char cmd[1024], out[8192];
    snprintf(cmd, sizeof(cmd),
             "doas /usr/local/bin/samir-installer-backend '%s' '%s' '%s' '%s' 2>&1",
             disk, user[0] ? user : "samir", pass[0] ? pass : "samiros", host[0] ? host : "samiros");
    samir_run_cmd(cmd, out, sizeof(out));

    GtkTextBuffer *buf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->log_view));
    gtk_text_buffer_set_text(buf, out[0] ? out : "Installer finished.", -1);
}

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    InstallerApp app = {0};
    app.win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(app.win), "Samir Installer");
    gtk_window_set_default_size(GTK_WINDOW(app.win), 600, 440);
    g_signal_connect(app.win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 16);
    gtk_container_add(GTK_CONTAINER(app.win), vbox);

    GtkWidget *hdr = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 12);
    if (g_file_test("/usr/share/samiros/branding/about-logo.png", G_FILE_TEST_EXISTS)) {
        GtkWidget *img = gtk_image_new_from_file("/usr/share/samiros/branding/about-logo.png");
        gtk_box_pack_start(GTK_BOX(hdr), img, FALSE, FALSE, 0);
    }
    GtkWidget *title = gtk_label_new("Install SamirOS to HDD or SSD");
    gtk_style_context_add_class(gtk_widget_get_style_context(title), "title");
    gtk_box_pack_start(GTK_BOX(hdr), title, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), hdr, FALSE, FALSE, 0);

    GtkWidget *grid = gtk_grid_new();
    gtk_grid_set_row_spacing(GTK_GRID(grid), 8);
    gtk_grid_set_column_spacing(GTK_GRID(grid), 12);

    app.disk_combo = gtk_combo_box_text_new();
    populate_disks(GTK_COMBO_BOX_TEXT(app.disk_combo));
    app.user_entry = gtk_entry_new();
    gtk_entry_set_text(GTK_ENTRY(app.user_entry), "samir");
    app.pass_entry = gtk_entry_new();
    gtk_entry_set_visibility(GTK_ENTRY(app.pass_entry), FALSE);
    gtk_entry_set_text(GTK_ENTRY(app.pass_entry), "samiros");
    app.host_entry = gtk_entry_new();
    gtk_entry_set_text(GTK_ENTRY(app.host_entry), "samiros");

    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("Target Drive"), 0, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.disk_combo, 1, 0, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("Username"), 0, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.user_entry, 1, 1, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("Password"), 0, 2, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.pass_entry, 1, 2, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), gtk_label_new("Hostname"), 0, 3, 1, 1);
    gtk_grid_attach(GTK_GRID(grid), app.host_entry, 1, 3, 1, 1);

    GtkWidget *inst_btn = gtk_button_new_with_label("Format Drive & Install SamirOS");
    gtk_style_context_add_class(gtk_widget_get_style_context(inst_btn), "danger");
    g_signal_connect(inst_btn, "clicked", G_CALLBACK(on_install_clicked), &app);

    app.log_view = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(app.log_view), FALSE);
    gtk_text_view_set_monospace(GTK_TEXT_VIEW(app.log_view), TRUE);
    GtkWidget *scr = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(scr), app.log_view);

    gtk_box_pack_start(GTK_BOX(vbox), grid, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), inst_btn, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), scr, TRUE, TRUE, 0);

    gtk_widget_show_all(app.win);
    gtk_main();
    return 0;
}
