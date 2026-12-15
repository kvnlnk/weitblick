#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include "flutter/generated_plugin_registrant.h"

// Channel shared with lib/src/platform/runner_channel.dart.
static constexpr char kChannelName[] = "de.weitblick/runner";

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  // The single app window; Dart switches it between popover, card and settings.
  GtkWindow* window;
  FlMethodChannel* channel;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Tells Dart about a runner event ("activated", "closeRequested", "focusLost").
static void send_event(MyApplication* self, const gchar* event) {
  if (self->channel == nullptr) return;
  fl_method_channel_invoke_method(self->channel, event, nullptr, nullptr,
                                  nullptr, nullptr);
}

// The title bar's close button and Alt+F4 hide the window; the app keeps
// running in the tray.
static gboolean delete_event_cb(GtkWidget* widget, GdkEvent* event,
                                MyApplication* self) {
  gtk_widget_hide(widget);
  send_event(self, "closeRequested");
  return TRUE;
}

// The popover closes when it loses the focus; Dart decides per mode.
static gboolean focus_out_event_cb(GtkWidget* widget, GdkEvent* event,
                                   MyApplication* self) {
  send_event(self, "focusLost");
  return FALSE;
}

// Removes the frame size the window manager noted on the window.
//
// Mutter sets _NET_FRAME_EXTENTS for the settings window's title bar and leaves
// it there when the same window is shown again without a frame. GDK trusts the
// property, so nativeapi took a title bar that is no longer there off the
// height, and popover and card were cut off at the bottom. Reading the bounds
// back adds the same amount, so Dart cannot notice it.
static void clear_frame_extents(GtkWindow* window) {
  GdkWindow* gdk_window = gtk_widget_get_window(GTK_WIDGET(window));
  if (gdk_window == nullptr) return;
  gdk_property_delete(gdk_window,
                      gdk_atom_intern_static_string("_NET_FRAME_EXTENTS"));
}

// Calls from Dart.
static void method_call_cb(FlMethodChannel* channel, FlMethodCall* method_call,
                           gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  const gchar* method = fl_method_call_get_name(method_call);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (g_strcmp0(method, "configureWindow") == 0) {
    // Frame and window type, sent while the window is hidden: both only take
    // effect reliably before the window is mapped. Popover and card are
    // undecorated (Flutter draws their card and shadow on a transparent
    // window); the card is a notification window, which window managers
    // stack on top and never give the keyboard focus.
    FlValue* args = fl_method_call_get_args(method_call);
    FlValue* decorated = fl_value_lookup_string(args, "decorated");
    FlValue* notification = fl_value_lookup_string(args, "notification");
    if (self->window != nullptr && decorated != nullptr &&
        notification != nullptr) {
      gtk_window_set_decorated(self->window, fl_value_get_bool(decorated));
      if (!fl_value_get_bool(decorated)) clear_frame_extents(self->window);
      gtk_window_set_type_hint(self->window,
                               fl_value_get_bool(notification)
                                   ? GDK_WINDOW_TYPE_HINT_NOTIFICATION
                                   : GDK_WINDOW_TYPE_HINT_NORMAL);
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "setInputRegion") == 0) {
    // Popover and card: only the card takes mouse input, clicks on the
    // transparent shadow margin go to the windows below (X11 hands clicks on
    // transparent pixels to the window). No arguments: the whole window.
    FlValue* args = fl_method_call_get_args(method_call);
    if (self->window != nullptr) {
      GtkWidget* widget = GTK_WIDGET(self->window);
      if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP) {
        FlValue* x = fl_value_lookup_string(args, "x");
        FlValue* y = fl_value_lookup_string(args, "y");
        FlValue* width = fl_value_lookup_string(args, "width");
        FlValue* height = fl_value_lookup_string(args, "height");
        if (x != nullptr && y != nullptr && width != nullptr &&
            height != nullptr) {
          cairo_rectangle_int_t rect = {
              static_cast<int>(fl_value_get_int(x)),
              static_cast<int>(fl_value_get_int(y)),
              static_cast<int>(fl_value_get_int(width)),
              static_cast<int>(fl_value_get_int(height))};
          cairo_region_t* region = cairo_region_create_rectangle(&rect);
          gtk_widget_input_shape_combine_region(widget, region);
          cairo_region_destroy(region);
        }
      } else {
        gtk_widget_input_shape_combine_region(widget, nullptr);
      }
    }
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "beep") == 0) {
    GdkDisplay* display = self->window != nullptr
                              ? gtk_widget_get_display(GTK_WIDGET(self->window))
                              : gdk_display_get_default();
    if (display != nullptr) gdk_display_beep(display);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  fl_method_call_respond(method_call, response, nullptr);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  // Single instance: a second start activates this one, which shows the popover.
  if (self->window != nullptr) {
    send_event(self, "activated");
    return;
  }

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  self->window = window;
  gtk_window_set_default_size(window, 372, 540);
  gtk_window_set_title(window, "Weitblick");
  // Undecorated from the start, so the window never gets mapped with a frame;
  // only the settings turn the frame on (configureWindow).
  gtk_window_set_decorated(window, FALSE);

  // Transparent window, so the popover and the card can have round corners
  // and a shadow. Needs a compositor (every current desktop runs one); without
  // it the corners show black.
  GdkScreen* screen = gtk_window_get_screen(window);
  GdkVisual* visual = gdk_screen_get_rgba_visual(screen);
  if (visual != nullptr && gdk_screen_is_composited(screen)) {
    gtk_widget_set_visual(GTK_WIDGET(window), visual);
  }
  gtk_widget_set_app_paintable(GTK_WIDGET(window), TRUE);

  g_signal_connect(window, "delete-event", G_CALLBACK(delete_event_cb), self);
  g_signal_connect(window, "focus-out-event", G_CALLBACK(focus_out_event_cb),
                   self);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  gdk_rgba_parse(&background_color, "rgba(0,0,0,0)");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // The window stays hidden: the app starts in the tray and Dart shows the
  // window when needed. Realize it so Flutter can render and nativeapi finds it.
  gtk_widget_realize(GTK_WIDGET(window));
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)), kChannelName,
      FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(self->channel, method_call_cb, self,
                                            nullptr);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  // In a second instance this forwards the activation to the first one over
  // D-Bus and returns.
  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
  // A tray app has no visible window most of the time; keep running anyway.
  g_application_hold(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  g_clear_object(&self->channel);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  // A unique application (no G_APPLICATION_NON_UNIQUE): the session bus keeps
  // a single instance per user.
  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_DEFAULT_FLAGS, nullptr));
}
