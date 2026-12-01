#include <stdlib.h>

#include "my_application.h"

int main(int argc, char** argv) {
  // Weitblick runs under X11, on Wayland sessions through XWayland: Wayland
  // lets no app place its own windows or keep them on top, which the tray
  // popover and the break card need. An explicit GDK_BACKEND from the
  // environment wins, so `GDK_BACKEND=wayland weitblick` still runs natively.
  setenv("GDK_BACKEND", "x11", 0);

  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
