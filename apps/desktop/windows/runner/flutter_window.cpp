#include "flutter_window.h"

#include <dwmapi.h>
#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>

#include <cmath>
#include <optional>
#include <utility>

#include "flutter/generated_plugin_registrant.h"
#include "single_instance.h"

namespace {

// Channel shared with lib/src/platform/runner_channel.dart.
constexpr char kChannelName[] = "de.weitblick/runner";

constexpr UINT_PTR kClickThroughTimer = 1;
constexpr UINT kClickThroughIntervalMs = 30;
constexpr UINT_PTR kUncloakTimer = 2;
// Flutter normally draws within a frame or two; after this long the window is
// shown in any case.
constexpr UINT kUncloakTimeoutMs = 300;

// Posted to itself when the break card got activated after all.
constexpr UINT kHandBackFocusMessage = WM_APP + 1;

constexpr DWORD kFramedStyle = WS_OVERLAPPEDWINDOW;
constexpr DWORD kFramelessStyle = WS_POPUP;

// The window is always placed on the primary display, whose origin is (0, 0)
// in logical and in physical pixels.
UINT PrimaryDpi() {
  const POINT origin = {0, 0};
  return FlutterDesktopGetDpiForMonitor(
      ::MonitorFromPoint(origin, MONITOR_DEFAULTTOPRIMARY));
}

double PrimaryScale() { return PrimaryDpi() / 96.0; }

std::wstring Utf16(const std::string& utf8) {
  if (utf8.empty()) return std::wstring();
  const int length = ::MultiByteToWideChar(
      CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
  std::wstring utf16(length, L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                        utf16.data(), length);
  return utf16;
}

// Whether |window| is an app window the user can go on working in: not the
// taskbar, not minimized, not on another virtual desktop.
bool CanTakeFocus(HWND window, HWND self) {
  if (window == nullptr || window == self || !::IsWindowVisible(window) ||
      ::IsIconic(window) || !::IsWindowEnabled(window)) {
    return false;
  }
  if (::GetWindowLongPtr(window, GWL_EXSTYLE) &
      (WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE)) {
    return false;
  }
  DWORD cloaked = 0;
  ::DwmGetWindowAttribute(window, DWMWA_CLOAKED, &cloaked, sizeof(cloaked));
  return cloaked == 0;
}

// The value of |key| in the map |arguments|, or nullptr.
template <typename T>
const T* Argument(const flutter::EncodableValue* arguments, const char* key) {
  if (arguments == nullptr) return nullptr;
  const auto* map = std::get_if<flutter::EncodableMap>(arguments);
  if (map == nullptr) return nullptr;
  const auto it = map->find(flutter::EncodableValue(key));
  return it == map->end() ? nullptr : std::get_if<T>(&it->second);
}

// A number that Dart sent as a double or as an int.
std::optional<double> Number(const flutter::EncodableValue* arguments,
                             const char* key) {
  if (const auto* value = Argument<double>(arguments, key)) return *value;
  if (const auto* value = Argument<int32_t>(arguments, key)) return *value;
  return std::nullopt;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  ApplyMode(mode_);
  // The engine focuses its view on its own, which would bring the hidden
  // window to the foreground and take the keyboard away from the app the user
  // is working in. A disabled window cannot get the focus.
  ::EnableWindow(GetHandle(), FALSE);
  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), kChannelName,
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const MethodCall& call, std::unique_ptr<MethodResult> result) {
        OnMethodCall(call, std::move(result));
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  return true;
}

void FlutterWindow::OnDestroy() {
  channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::OnMethodCall(const MethodCall& call,
                                 std::unique_ptr<MethodResult> result) {
  const std::string& method = call.method_name();
  const flutter::EncodableValue* arguments = call.arguments();
  if (method == "showWindow") {
    const auto* mode = Argument<std::string>(arguments, "mode");
    const auto* title = Argument<std::string>(arguments, "title");
    const auto content = ReadRect(arguments);
    if (mode == nullptr || title == nullptr || !content) {
      result->Error("bad-arguments", "showWindow needs mode, title and a rect");
      return;
    }
    // The welcome window has the frame and size of the settings.
    ShowAs(*mode == "settings" || *mode == "welcome" ? Mode::kSettings
           : *mode == "card"                         ? Mode::kCard
                                                     : Mode::kPopover,
           Utf16(*title), *content);
    result->Success();
  } else if (method == "moveWindow") {
    const auto content = ReadRect(arguments);
    if (!content) {
      result->Error("bad-arguments", "moveWindow needs a rect");
      return;
    }
    if (mode_ != Mode::kSettings) {
      Place(*content, nullptr, SWP_NOZORDER | SWP_NOACTIVATE);
    }
    result->Success();
  } else if (method == "setTitle") {
    const auto* title = Argument<std::string>(arguments, "title");
    if (title == nullptr) {
      result->Error("bad-arguments", "setTitle needs a title");
      return;
    }
    ::SetWindowTextW(GetHandle(), Utf16(*title).c_str());
    result->Success();
  } else if (method == "hideWindow") {
    Hide();
    result->Success();
  } else if (method == "setInputRegion") {
    // No arguments: the whole window takes input.
    input_region_ = ReadRect(arguments);
    result->Success();
  } else if (method == "beep") {
    ::MessageBeep(MB_ICONASTERISK);
    result->Success();
  } else {
    result->NotImplemented();
  }
}

std::optional<FlutterWindow::LogicalRect> FlutterWindow::ReadRect(
    const flutter::EncodableValue* arguments) {
  const auto x = Number(arguments, "x");
  const auto y = Number(arguments, "y");
  const auto width = Number(arguments, "width");
  const auto height = Number(arguments, "height");
  if (!x || !y || !width || !height) return std::nullopt;
  return LogicalRect{*x, *y, *width, *height};
}

void FlutterWindow::SendEvent(const std::string& event) {
  if (channel_) channel_->InvokeMethod(event, nullptr);
}

void FlutterWindow::ShowAs(Mode mode, const std::wstring& title,
                           const LogicalRect& content) {
  const HWND window = GetHandle();
  const bool was_visible = ::IsWindowVisible(window) != FALSE;
  changing_ = true;
  const HWND foreground = ::GetForegroundWindow();
  if (foreground != window) previous_foreground_ = foreground;
  ::EnableWindow(window, TRUE);
  ::SetWindowTextW(window, title.c_str());
  if (mode == Mode::kSettings && mode_ == mode && was_visible) {
    // Already open, maybe minimized or moved by the user: leave it there.
    if (::IsIconic(window)) ::ShowWindow(window, SW_RESTORE);
  } else {
    // The popover had the focus, the card must not.
    if (mode == Mode::kCard) HandBackFocus();
    if (was_visible) ::ShowWindow(window, SW_HIDE);
    ApplyMode(mode);
    CloakUntilNextFrame();
    Place(content, mode == Mode::kSettings ? HWND_NOTOPMOST : HWND_TOPMOST,
          SWP_SHOWWINDOW | SWP_NOACTIVATE);
  }
  if (mode != Mode::kCard) {
    ::SetForegroundWindow(window);
  }
  changing_ = false;
}

void FlutterWindow::Hide() {
  changing_ = true;
  ::KillTimer(GetHandle(), kClickThroughTimer);
  HandBackFocus();
  ::ShowWindow(GetHandle(), SW_HIDE);
  ::EnableWindow(GetHandle(), FALSE);
  changing_ = false;
}

void FlutterWindow::HandBackFocus() {
  const HWND window = GetHandle();
  if (::GetForegroundWindow() != window) return;
  HWND target = previous_foreground_;
  if (!CanTakeFocus(target, window)) {
    // After a click on the tray icon that was the taskbar: take the topmost
    // app window instead.
    target = ::GetTopWindow(nullptr);
    while (target != nullptr && !CanTakeFocus(target, window)) {
      target = ::GetWindow(target, GW_HWNDNEXT);
    }
  }
  if (target != nullptr) ::SetForegroundWindow(target);
}

void FlutterWindow::ApplyMode(Mode mode) {
  const HWND window = GetHandle();
  mode_ = mode;
  const bool framed = mode == Mode::kSettings;

  // WS_EX_TOOLWINDOW keeps popover and card out of the taskbar and Alt+Tab.
  // WS_EX_LAYERED is what makes WS_EX_TRANSPARENT let clicks through to other
  // processes (SetClickThrough).
  LONG_PTR ex_style = ::GetWindowLongPtr(window, GWL_EXSTYLE);
  ex_style &= ~(WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_LAYERED |
                WS_EX_TRANSPARENT);
  if (!framed) ex_style |= WS_EX_TOOLWINDOW | WS_EX_LAYERED;
  if (mode == Mode::kCard) ex_style |= WS_EX_NOACTIVATE;
  ::SetWindowLongPtr(window, GWL_EXSTYLE, ex_style);
  ::SetWindowLongPtr(window, GWL_STYLE, framed ? kFramedStyle : kFramelessStyle);
  if (!framed) ::SetLayeredWindowAttributes(window, 0, 255, LWA_ALPHA);

  // With an empty blur region the compositor honors the alpha channel of the
  // content: round corners and the shadow around popover and card.
  const HRGN region = ::CreateRectRgn(0, 0, -1, -1);
  DWM_BLURBEHIND blur = {};
  blur.dwFlags = DWM_BB_ENABLE | DWM_BB_BLURREGION;
  blur.fEnable = !framed;
  blur.hRgnBlur = region;
  ::DwmEnableBlurBehindWindow(window, &blur);
  ::DeleteObject(region);

  ::SetWindowPos(window, nullptr, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE |
                     SWP_FRAMECHANGED);
  ::KillTimer(window, kClickThroughTimer);
  if (!framed) {
    ::SetTimer(window, kClickThroughTimer, kClickThroughIntervalMs, nullptr);
  }
}

void FlutterWindow::Place(const LogicalRect& content, HWND insert_after,
                          UINT flags) {
  const HWND window = GetHandle();
  const double scale = PrimaryScale();
  RECT target;
  target.left = std::lround(content.x * scale);
  target.top = std::lround(content.y * scale);
  // Rounded up, so the content is never cut off.
  target.right = target.left + static_cast<LONG>(std::ceil(content.width * scale));
  target.bottom = target.top + static_cast<LONG>(std::ceil(content.height * scale));
  if (mode_ == Mode::kSettings) {
    ::AdjustWindowRectExForDpi(
        &target, kFramedStyle, FALSE,
        static_cast<DWORD>(::GetWindowLongPtr(window, GWL_EXSTYLE)),
        PrimaryDpi());
  }
  const auto move = [&] {
    ::SetWindowPos(window, insert_after, target.left, target.top,
                   target.right - target.left, target.bottom - target.top, flags);
  };
  move();
  // Coming from a display with another scale, the window is resized once more
  // in the middle of the move (WM_DPICHANGED).
  RECT actual;
  if (::GetWindowRect(window, &actual) && !::EqualRect(&actual, &target)) move();
}

void FlutterWindow::CloakUntilNextFrame() {
  const BOOL cloak = TRUE;
  ::DwmSetWindowAttribute(GetHandle(), DWMWA_CLOAK, &cloak, sizeof(cloak));
  ::SetTimer(GetHandle(), kUncloakTimer, kUncloakTimeoutMs, nullptr);
  flutter_controller_->engine()->SetNextFrameCallback([this] { Uncloak(); });
}

void FlutterWindow::Uncloak() {
  const BOOL cloak = FALSE;
  ::KillTimer(GetHandle(), kUncloakTimer);
  ::DwmSetWindowAttribute(GetHandle(), DWMWA_CLOAK, &cloak, sizeof(cloak));
}

void FlutterWindow::UpdateClickThrough() {
  if (mode_ == Mode::kSettings) return;
  POINT cursor;
  if (!input_region_ || !::GetCursorPos(&cursor) ||
      !::ScreenToClient(GetHandle(), &cursor)) {
    SetClickThrough(false);
    return;
  }
  const double scale = PrimaryScale();
  const double x = cursor.x / scale - input_region_->x;
  const double y = cursor.y / scale - input_region_->y;
  SetClickThrough(x < 0 || y < 0 || x >= input_region_->width ||
                  y >= input_region_->height);
}

void FlutterWindow::SetClickThrough(bool click_through) {
  const LONG_PTR current = ::GetWindowLongPtr(GetHandle(), GWL_EXSTYLE);
  const LONG_PTR wanted = click_through ? current | WS_EX_TRANSPARENT
                                        : current & ~WS_EX_TRANSPARENT;
  if (wanted != current) ::SetWindowLongPtr(GetHandle(), GWL_EXSTYLE, wanted);
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Before Flutter, which would end the app: the close button and Alt+F4 hide
  // the window, the app keeps running in the tray.
  if (message == WM_CLOSE) {
    Hide();
    SendEvent("closeRequested");
    return 0;
  }
  if (message == InstanceMessage()) {
    SendEvent(wparam == static_cast<WPARAM>(InstanceRequest::kQuit)
                  ? "quitRequested"
                  : "activated");
    return 0;
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;

    case WM_TIMER:
      if (wparam == kClickThroughTimer) {
        UpdateClickThrough();
        return 0;
      }
      if (wparam == kUncloakTimer) {
        Uncloak();
        return 0;
      }
      break;

    case WM_MOUSEACTIVATE:
      // The buttons of the card work without activating it.
      if (mode_ == Mode::kCard) return MA_NOACTIVATE;
      break;

    case WM_ACTIVATE:
      if (LOWORD(wparam) == WA_INACTIVE) {
        // The popover closes when it loses the focus; Dart decides per mode.
        if (!changing_) SendEvent("focusLost");
        return 0;
      }
      if (mode_ == Mode::kCard) {
        // Not from here: the activation is still under way.
        ::PostMessageW(hwnd, kHandBackFocusMessage, 0, 0);
        return 0;
      }
      break;

    case kHandBackFocusMessage:
      if (mode_ == Mode::kCard) HandBackFocus();
      return 0;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
