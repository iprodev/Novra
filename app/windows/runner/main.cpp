#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

namespace {

// Hands the novra:// link the program was started with, if any, to the
// Novra that already runs, and brings its window forward. The system
// starts the program for each link it opens.
void HandToRunning(const std::vector<std::string>& arguments) {
  HWND running = ::FindWindowW(kNovraWindowClass, L"Novra");
  if (!running) {
    return;
  }
  for (const std::string& argument : arguments) {
    if (argument.rfind("novra://", 0) == 0) {
      COPYDATASTRUCT data{kNovraLinkMessage, static_cast<DWORD>(argument.size()),
                          const_cast<char*>(argument.data())};
      ::SendMessageW(running, WM_COPYDATA, 0,
                     reinterpret_cast<LPARAM>(&data));
    }
  }
  if (::IsIconic(running)) {
    ::ShowWindow(running, SW_RESTORE);
  }
  ::SetForegroundWindow(running);
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // One Novra a user: a second start hands its link to the first.
  ::CreateMutexW(nullptr, TRUE, L"Local\\app.iprodev.novra");
  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    HandToRunning(GetCommandLineArguments());
    return EXIT_SUCCESS;
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(430, 760);
  if (!window.Create(L"Novra", origin, size)) {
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
