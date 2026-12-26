#include "pudu_webview_gtk.h"

#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

typedef int32_t (*PuduGtkOsHandler)(pudu_field *fields, int count);

typedef struct {
  const char *kind;
  int expected_count;
  PuduGtkOsHandler handler;
} PuduGtkOsFactory;

static gboolean pudu_gtk_power_watching = FALSE;

static char *pudu_gtk_field_dup(pudu_field field) {
  return g_strndup((const char *)field.data, field.length);
}

static int32_t pudu_gtk_clip_read(pudu_field *fields, int count) {
  (void)count;
  g_autofree char *ticket = pudu_gtk_field_dup(fields[2]);
  GtkClipboard *cb = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
  g_autofree char *text = gtk_clipboard_wait_for_text(cb);
  const char *ev[] = {"clipboard", ticket, text != NULL ? text : ""};
  pudu_event(ev, 3);
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_gtk_clip_write(pudu_field *fields, int count) {
  (void)count;
  GtkClipboard *cb = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
  gtk_clipboard_set_text(cb, (const char *)fields[2].data, (gint)fields[2].length);
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_gtk_clip_write_html(pudu_field *fields, int count) {
  (void)count;
  GtkClipboard *cb = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
  gtk_clipboard_set_text(cb, (const char *)fields[3].data, (gint)fields[3].length);
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_gtk_clip_clear(pudu_field *fields, int count) {
  (void)fields; (void)count;
  GtkClipboard *cb = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
  gtk_clipboard_clear(cb);
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_gtk_displays(pudu_field *fields, int count) {
  (void)count;
  g_autofree char *ticket = pudu_gtk_field_dup(fields[2]);
  GdkDisplay *display = gdk_display_get_default();
  GString *rows = g_string_new("");
  if (display != NULL) {
    int n = gdk_display_get_n_monitors(display);
    for (int i = 0; i < n; i++) {
      GdkMonitor *mon = gdk_display_get_monitor(display, i);
      GdkRectangle geom = {0}, work = {0};
      gdk_monitor_get_geometry(mon, &geom);
      gdk_monitor_get_workarea(mon, &work);
      int scale = gdk_monitor_get_scale_factor(mon) * 1000;
      int hz = gdk_monitor_get_refresh_rate(mon) / 1000;
      if (hz <= 0) hz = 60;
      const char *model = gdk_monitor_get_model(mon);
      gboolean primary = gdk_monitor_is_primary(mon);
      if (i > 0) g_string_append_c(rows, '\n');
      g_string_append_printf(rows, "%d\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d",
                             i, model != NULL ? model : "Display",
                             geom.x, geom.y, geom.width, geom.height,
                             work.x, work.y, work.width, work.height,
                             scale, hz, primary ? 1 : 0);
    }
  }
  const char *ev[] = {"displays", ticket, rows->str};
  pudu_event(ev, 3);
  g_string_free(rows, TRUE);
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_gtk_power_watch(pudu_field *fields, int count) {
  (void)count;
  pudu_gtk_power_watching = pudu_field_is(fields[2], "1");
  (void)pudu_gtk_power_watching;
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_gtk_notify(pudu_field *fields, int count) {
  (void)count;
  g_autofree char *title = pudu_gtk_field_dup(fields[3]);
  g_autofree char *body = pudu_gtk_field_dup(fields[4]);
  char *argv[] = {"notify-send", "--", title, body, NULL};
  g_spawn_async(NULL, argv, NULL, G_SPAWN_SEARCH_PATH, NULL, NULL, NULL, NULL);
  return PUDU_WEBVIEW_DONE;
}

/* pkcheck exit statuses and the outcome word each means; any other status,
   or a process that did not exit normally, is a failed verification. */
typedef struct {
  int status;
  const char *outcome;
} PuduGtkVerifyOutcome;

static const PuduGtkVerifyOutcome PUDU_GTK_VERIFY_OUTCOMES[] = {
  { 0, "verified" },
  { 3, "cancelled" },
  { 4, "unavailable" },
};

/* The application's own polkit action, `org.pudu.app.<package>.verify`, which
   its package installs with `auth_self` defaults so every request challenges
   the current user. The package name is the installed executable's name; a
   name outside [a-z0-9-] yields no action. An action the system does not know
   (a development run, an unpackaged binary) never authorizes, so the answer
   is unavailable or failed, never verified. */
static char *pudu_gtk_verify_action(void) {
  g_autofree char *executable = g_file_read_link("/proc/self/exe", NULL);
  if (executable == NULL) return NULL;
  g_autofree char *name = g_path_get_basename(executable);
  if (name[0] == '\0') return NULL;
  for (const char *c = name; *c != '\0'; ++c) {
    if (!((*c >= 'a' && *c <= 'z') || (*c >= '0' && *c <= '9') || *c == '-')) return NULL;
  }
  return g_strdup_printf("org.pudu.app.%s.verify", name);
}

static void pudu_gtk_verified(GPid pid, gint wait_status, gpointer data) {
  char *ticket = data;
  const char *outcome = "failed";
  if (WIFEXITED(wait_status)) {
    int code = WEXITSTATUS(wait_status);
    for (size_t i = 0; i < sizeof(PUDU_GTK_VERIFY_OUTCOMES) / sizeof(PUDU_GTK_VERIFY_OUTCOMES[0]); ++i) {
      if (code == PUDU_GTK_VERIFY_OUTCOMES[i].status) outcome = PUDU_GTK_VERIFY_OUTCOMES[i].outcome;
    }
  }
  const char *ev[] = {"verified", ticket, outcome};
  pudu_event(ev, 3);
  g_spawn_close_pid(pid);
  g_free(ticket);
}

/* polkit asks the session's authentication agent to verify the person for
   this process; the agent shows the action's own message, so the reason is
   not displayed here. The answer arrives through a child watch on the main
   loop, which owns the event buffer. Root is authorized without a challenge,
   so a root process, a missing action or a missing pkcheck all answer
   unavailable rather than letting an authorization stand for the person. */
static int32_t pudu_gtk_verify(pudu_field *fields, int count) {
  (void)count;
  char *ticket = pudu_gtk_field_dup(fields[2]);
  g_autofree char *action = pudu_gtk_verify_action();
  if (geteuid() == 0 || action == NULL) {
    const char *ev[] = {"verified", ticket, "unavailable"};
    pudu_event(ev, 3);
    g_free(ticket);
    return PUDU_WEBVIEW_DONE;
  }
  g_autofree char *process = g_strdup_printf("%d", (int)getpid());
  char *argv[] = {"pkcheck", "--action-id", action, "--process", process, "--allow-user-interaction", NULL};
  GPid pid = 0;
  GSpawnFlags flags = G_SPAWN_SEARCH_PATH | G_SPAWN_DO_NOT_REAP_CHILD | G_SPAWN_STDOUT_TO_DEV_NULL | G_SPAWN_STDERR_TO_DEV_NULL;
  if (!g_spawn_async(NULL, argv, NULL, flags, NULL, NULL, &pid, NULL)) {
    const char *ev[] = {"verified", ticket, "unavailable"};
    pudu_event(ev, 3);
    g_free(ticket);
    return PUDU_WEBVIEW_DONE;
  }
  g_child_watch_add(pid, pudu_gtk_verified, ticket);
  return PUDU_WEBVIEW_DONE;
}

static const PuduGtkOsFactory PUDU_GTK_SYSTEM_FACTORIES[] = {
  { "clipboard-read", 3, pudu_gtk_clip_read },
  { "verify", 4, pudu_gtk_verify },
  { "clipboard-write", 3, pudu_gtk_clip_write },
  { "clipboard-write-html", 4, pudu_gtk_clip_write_html },
  { "clipboard-clear", 2, pudu_gtk_clip_clear },
  { "displays", 3, pudu_gtk_displays },
  { "power-watch", 3, pudu_gtk_power_watch },
  { "notify", 7, pudu_gtk_notify },
};

static int32_t pudu_gtk_system_command(pudu_field *fields, int count) {
  if (count < 2) return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "a system record is too short");
  for (size_t i = 0; i < sizeof(PUDU_GTK_SYSTEM_FACTORIES) / sizeof(PUDU_GTK_SYSTEM_FACTORIES[0]); ++i) {
    if (pudu_field_is(fields[1], PUDU_GTK_SYSTEM_FACTORIES[i].kind) && count == PUDU_GTK_SYSTEM_FACTORIES[i].expected_count) {
      return PUDU_GTK_SYSTEM_FACTORIES[i].handler(fields, count);
    }
  }
  return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "unknown system command");
}

static int32_t pudu_gtk_tray_unsupported(pudu_field *fields, int count) {
  (void)fields; (void)count;
  return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "system tray requires a desktop status-notifier host on Linux");
}

static int32_t pudu_gtk_shortcut_unsupported(pudu_field *fields, int count) {
  (void)fields; (void)count;
  return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "global shortcuts require a desktop portal on Linux");
}

static const PuduGtkOsFactory PUDU_GTK_OS_FACTORIES[] = {
  { "system", 0, pudu_gtk_system_command },
  { "tray", 0, pudu_gtk_tray_unsupported },
  { "shortcut", 0, pudu_gtk_shortcut_unsupported },
};

int32_t pudu_gtk_os_command(pudu_field *fields, int count) {
  for (size_t i = 0; i < sizeof(PUDU_GTK_OS_FACTORIES) / sizeof(PUDU_GTK_OS_FACTORIES[0]); ++i) {
    if (pudu_field_is(fields[0], PUDU_GTK_OS_FACTORIES[i].kind)) {
      return PUDU_GTK_OS_FACTORIES[i].handler(fields, count);
    }
  }
  return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "unknown os record");
}

static const char *const PUDU_GTK_VIBRANCY_KINDS[] = {
  "sidebar", "hud", "popover", "sheet", "under-window",
};

int32_t pudu_gtk_window_vibrancy(PuduWindow *owner, const char *kind) {
  if (strcmp(kind, "none") == 0) {
    gtk_widget_set_app_paintable(owner->window, FALSE);
    return PUDU_WEBVIEW_DONE;
  }
  for (size_t i = 0; i < sizeof(PUDU_GTK_VIBRANCY_KINDS) / sizeof(PUDU_GTK_VIBRANCY_KINDS[0]); ++i) {
    if (strcmp(kind, PUDU_GTK_VIBRANCY_KINDS[i]) == 0) {
      GdkScreen *screen = gtk_widget_get_screen(owner->window);
      GdkVisual *visual = screen != NULL ? gdk_screen_get_rgba_visual(screen) : NULL;
      if (visual == NULL) {
        return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "compositor RGBA visual is unavailable");
      }
      gtk_widget_set_visual(owner->window, visual);
      gtk_widget_set_app_paintable(owner->window, TRUE);
      return PUDU_WEBVIEW_DONE;
    }
  }
  return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "vibrancy material is not supported on Linux");
}
