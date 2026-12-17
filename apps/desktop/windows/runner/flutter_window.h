#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>
#include <optional>
#include <string>

#include "win32_window.h"

// The single app window. Dart decides what it shows and where
// (lib/src/platform/windows_window.dart); this class switches its frame, focus
// policy and transparency:
//
// - the popover: no frame, transparent around the card, on top, takes the focus,
// - the break card: the same, but it never takes the focus, not even when clicked,
// - the settings: a normal window with a title bar.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  using MethodCall = flutter::MethodCall<flutter::EncodableValue>;
  using MethodResult = flutter::MethodResult<flutter::EncodableValue>;

  enum class Mode { kPopover, kCard, kSettings };

  // A rectangle in logical pixels, as Dart sends it.
  struct LogicalRect {
    double x = 0;
    double y = 0;
    double width = 0;
    double height = 0;
  };

  // Calls from Dart.
  void OnMethodCall(const MethodCall& call,
                    std::unique_ptr<MethodResult> result);
  static std::optional<LogicalRect> ReadRect(
      const flutter::EncodableValue* arguments);

  // Tells Dart about an event ("activated", "closeRequested", "focusLost",
  // "quitRequested").
  void SendEvent(const std::string& event);

  void ShowAs(Mode mode, const std::wstring& title, const LogicalRect& content);
  void Hide();

  // Gives the keyboard focus back to the window that had it before, if this
  // window has it. Hiding alone sometimes leaves the hidden window in the
  // foreground, and what the user types is lost.
  void HandBackFocus();

  // Styles of the hidden window for |mode|.
  void ApplyMode(Mode mode);

  // Moves the window so that its content covers |content|; |flags| and
  // |insert_after| go to SetWindowPos.
  void Place(const LogicalRect& content, HWND insert_after, UINT flags);

  // Keeps the visible window off the screen until Flutter has drawn the new
  // content, so the previous one never flashes up.
  void CloakUntilNextFrame();
  void Uncloak();

  // Lets clicks next to the input region through to the windows below, by
  // following the mouse: Windows asks the window itself only about windows of
  // the same process.
  void UpdateClickThrough();
  void SetClickThrough(bool click_through);

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;

  Mode mode_ = Mode::kPopover;
  std::optional<LogicalRect> input_region_;

  // Set while this class itself shows, hides or restyles the window: losing
  // the focus then is nothing the user did.
  bool changing_ = false;

  // The window that was in the foreground when this one was shown.
  HWND previous_foreground_ = nullptr;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
