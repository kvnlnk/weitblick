#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "single_instance.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  std::vector<std::string> command_line_arguments = GetCommandLineArguments();
  const bool quit =
      std::find(command_line_arguments.begin(), command_line_arguments.end(),
                "--quit") != command_line_arguments.end();
  if (!ClaimSingleInstance()) {
    const bool reached = SendToRunningInstance(
        quit ? InstanceRequest::kQuit : InstanceRequest::kActivate);
    return reached ? EXIT_SUCCESS : EXIT_FAILURE;
  }
  if (quit) return EXIT_SUCCESS;

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");
  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  // The window stays hidden: the app starts in the tray and Dart shows the
  // window when needed. The size is the one of the popover.
  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(372, 540);
  if (!window.Create(L"Weitblick", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
