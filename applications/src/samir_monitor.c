#include "samir_common.h"
#include <sys/statvfs.h>

typedef struct {
    GtkWidget *ram_label;
    GtkWidget *ram_bar;
    GtkWidget *cpu_label;
    GtkWidget *cpu_bar;
    GtkWidget *disk_label;
    GtkWidget *disk_bar;
    GtkWidget *proc_view;
    unsigned long long prev_total;
    unsigned long long prev_idle;
} MonitorApp;

static gboolean update_metrics(gpointer data) {
    MonitorApp *app = (MonitorApp *)data;

    /* Real RAM from /proc/meminfo */
    FILE *mf = fopen("/proc/meminfo", "r");
    long mem_total = 0, mem_avail = 0;
    if (mf) {
        char line[128];
        while (fgets(line, sizeof(line), mf)) {
            if (sscanf(line, "MemTotal: %ld kB", &mem_total) == 1) continue;
            if (sscanf(line, "MemAvailable: %ld kB", &mem_avail) == 1) continue;
        }
        fclose(mf);
    }
    long mem_used = mem_total - mem_avail;
    double ram_frac = (mem_total > 0) ? (double)mem_used / mem_total : 0.0;
    char buf[256];
    snprintf(buf, sizeof(buf), "RAM Used: %ld MB / %ld MB (%.1f%%)", mem_used / 1024, mem_total / 1024, ram_frac * 100.0);
    gtk_label_set_text(GTK_LABEL(app->ram_label), buf);
    gtk_progress_bar_set_fraction(GTK_PROGRESS_BAR(app->ram_bar), ram_frac);

    /* Real CPU from /proc/stat */
    FILE *cf = fopen("/proc/stat", "r");
    if (cf) {
        unsigned long long u=0, n=0, s=0, id=0, io=0, irq=0, sirq=0;
        if (fscanf(cf, "cpu %llu %llu %llu %llu %llu %llu %llu", &u, &n, &s, &id, &io, &irq, &sirq) >= 4) {
            unsigned long long idle = id + io;
            unsigned long long total = u + n + s + idle + irq + sirq;
            unsigned long long dt = total - app->prev_total;
            unsigned long long di = idle - app->prev_idle;
            double cpu_frac = (dt > 0 && app->prev_total > 0) ? (double)(dt - di) / dt : 0.0;
            app->prev_total = total;
            app->prev_idle = idle;
            snprintf(buf, sizeof(buf), "CPU Utilization: %.1f%%", cpu_frac * 100.0);
            gtk_label_set_text(GTK_LABEL(app->cpu_label), buf);
            gtk_progress_bar_set_fraction(GTK_PROGRESS_BAR(app->cpu_bar), cpu_frac);
        }
        fclose(cf);
    }

    /* Real Disk from statvfs("/") */
    struct statvfs st;
    if (statvfs("/", &st) == 0 && st.f_blocks > 0) {
        unsigned long long total_mb = ((unsigned long long)st.f_blocks * st.f_frsize) / (1024 * 1024);
        unsigned long long free_mb = ((unsigned long long)st.f_bavail * st.f_frsize) / (1024 * 1024);
        unsigned long long used_mb = total_mb - free_mb;
        double dfrac = (double)used_mb / total_mb;
        snprintf(buf, sizeof(buf), "Root Storage (/): %llu MB / %llu MB (%.1f%%)", used_mb, total_mb, dfrac * 100.0);
        gtk_label_set_text(GTK_LABEL(app->disk_label), buf);
        gtk_progress_bar_set_fraction(GTK_PROGRESS_BAR(app->disk_bar), dfrac);
    }

    /* Top processes by RSS */
    char ps_out[4096];
    samir_run_cmd("ps -eo pid,comm,rss,%cpu --sort=-rss | head -n 18", ps_out, sizeof(ps_out));
    GtkTextBuffer *tbuf = gtk_text_view_get_buffer(GTK_TEXT_VIEW(app->proc_view));
    gtk_text_buffer_set_text(tbuf, ps_out, -1);

    return TRUE;
}

int main(int argc, char *argv[]) {
    gtk_init(&argc, &argv);
    samir_apply_oled_css();

    MonitorApp app = {0};
    GtkWidget *win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(win), "Samir Monitor");
    gtk_window_set_default_size(GTK_WINDOW(win), 600, 440);
    g_signal_connect(win, "destroy", G_CALLBACK(gtk_main_quit), NULL);

    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 16);
    gtk_container_add(GTK_CONTAINER(win), vbox);

    app.ram_label = gtk_label_new("RAM:");
    gtk_widget_set_halign(app.ram_label, GTK_ALIGN_START);
    app.ram_bar = gtk_progress_bar_new();

    app.cpu_label = gtk_label_new("CPU:");
    gtk_widget_set_halign(app.cpu_label, GTK_ALIGN_START);
    app.cpu_bar = gtk_progress_bar_new();

    app.disk_label = gtk_label_new("Storage:");
    gtk_widget_set_halign(app.disk_label, GTK_ALIGN_START);
    app.disk_bar = gtk_progress_bar_new();

    app.proc_view = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(app.proc_view), FALSE);
    gtk_text_view_set_monospace(GTK_TEXT_VIEW(app.proc_view), TRUE);
    GtkWidget *scr = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(scr), app.proc_view);

    gtk_box_pack_start(GTK_BOX(vbox), app.ram_label, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), app.ram_bar, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), app.cpu_label, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), app.cpu_bar, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), app.disk_label, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), app.disk_bar, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(vbox), scr, TRUE, TRUE, 0);

    update_metrics(&app);
    g_timeout_add(1500, update_metrics, &app);

    gtk_widget_show_all(win);
    gtk_main();
    return 0;
}
