#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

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

  liquid_glass_backdrop_ = std::make_unique<LiquidGlassBackdrop>();
  liquid_glass_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "org.localsend.localsend_app/liquid_glass",
          &flutter::StandardMethodCodec::GetInstance());
  liquid_glass_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "apply") {
          bool enabled = false;
          bool dark = true;
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            if (auto it = args->find(flutter::EncodableValue("enabled"));
                it != args->end()) {
              if (const auto* v = std::get_if<bool>(&it->second)) {
                enabled = *v;
              }
            }
            if (auto it = args->find(flutter::EncodableValue("dark"));
                it != args->end()) {
              if (const auto* v = std::get_if<bool>(&it->second)) {
                dark = *v;
              }
            }
          }
          const bool native_active =
              liquid_glass_backdrop_ &&
              liquid_glass_backdrop_->Apply(GetHandle(), enabled, dark);
          result->Success(flutter::EncodableValue(native_active));
          return;
        }
        result->NotImplemented();
      });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  return true;
}

void FlutterWindow::OnDestroy() {
  liquid_glass_channel_ = nullptr;
  if (liquid_glass_backdrop_) {
    liquid_glass_backdrop_->Clear(GetHandle());
    liquid_glass_backdrop_ = nullptr;
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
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
    case WM_SIZE:
      if (wparam != SIZE_MINIMIZED && liquid_glass_backdrop_) {
        liquid_glass_backdrop_->Resize(LOWORD(lparam), HIWORD(lparam));
      }
      break;
    case WM_DWMCOLORIZATIONCOLORCHANGED: {
      LRESULT res =
          Win32Window::MessageHandler(hwnd, message, wparam, lparam);
      if (liquid_glass_backdrop_) {
        liquid_glass_backdrop_->ReapplyImmersiveDarkMode(hwnd);
      }
      return res;
    }
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
