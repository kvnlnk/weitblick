#include "single_instance.h"

namespace {

// Must match the window class in win32_window.cpp.
constexpr const wchar_t kWindowClassName[] = L"WEITBLICK_WINDOW";
constexpr const wchar_t kMutexName[] = L"Local\\de.weitblick.weitblick";
constexpr DWORD kQuitTimeoutMs = 10000;

}  // namespace

UINT InstanceMessage() {
  static const UINT message =
      ::RegisterWindowMessageW(L"de.weitblick.weitblick.instance");
  return message;
}

bool ClaimSingleInstance() {
  // Never closed: Windows releases the mutex when the process ends.
  const HANDLE mutex = ::CreateMutexW(nullptr, FALSE, kMutexName);
  // No handle means access denied: an instance with other rights holds it.
  return mutex != nullptr && ::GetLastError() != ERROR_ALREADY_EXISTS;
}

bool SendToRunningInstance(InstanceRequest request) {
  const HWND window = ::FindWindowW(kWindowClassName, nullptr);
  if (window == nullptr) return false;
  DWORD process_id = 0;
  ::GetWindowThreadProcessId(window, &process_id);

  // This process was just started by the user and may take the foreground;
  // the running one may not unless it is allowed to.
  ::AllowSetForegroundWindow(process_id);

  const HANDLE process = request == InstanceRequest::kQuit
                             ? ::OpenProcess(SYNCHRONIZE, FALSE, process_id)
                             : nullptr;
  ::PostMessageW(window, InstanceMessage(), static_cast<WPARAM>(request), 0);
  if (request != InstanceRequest::kQuit) return true;
  if (process == nullptr) return false;
  const DWORD result = ::WaitForSingleObject(process, kQuitTimeoutMs);
  ::CloseHandle(process);
  return result == WAIT_OBJECT_0;
}
