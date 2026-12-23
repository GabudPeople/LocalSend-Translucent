#include "liquid_glass_backdrop.h"

#include <DispatcherQueue.h>
#include <dwmapi.h>
#include <windows.ui.composition.interop.h>
#include <winrt/Windows.Foundation.Numerics.h>
#include <winrt/Windows.System.h>
#include <winrt/Windows.UI.Composition.Desktop.h>
#include <winrt/Windows.UI.Composition.h>
#include <winrt/base.h>

#include <algorithm>
#include <cctype>
#include <string>

#ifndef DWMWA_USE_HOSTBACKDROPBRUSH
#define DWMWA_USE_HOSTBACKDROPBRUSH 17
#endif

#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif

#ifndef DWMWA_WINDOW_CORNER_PREFERENCE
#define DWMWA_WINDOW_CORNER_PREFERENCE 33
#endif

#ifndef DWMWCP_ROUND
#define DWMWCP_ROUND 2
#endif

#ifndef DWMWA_BORDER_COLOR
#define DWMWA_BORDER_COLOR 34
#endif

#ifndef DWMWA_COLOR_DEFAULT
#define DWMWA_COLOR_DEFAULT 0xFFFFFFFF
#endif

#ifndef DWMWA_SYSTEMBACKDROP_TYPE
#define DWMWA_SYSTEMBACKDROP_TYPE 38
#endif

namespace {

enum class BackdropBackend {
  kHostBackdrop,
  kAccentBlur,
  kBlurBehind,
  kDwmAcrylic,
  kMica,
  kMicaAlt,
  kOpaque,
};

enum WindowCompositionAttrib {
  kWcaForceActiveWindowAppearance = 15,
  kWcaAccentPolicy = 19,
};

enum AccentState {
  kAccentDisabled = 0,
  kAccentEnableTransparentGradient = 2,
  kAccentEnableBlurBehind = 3,
  kAccentEnableAcrylicBlurBehind = 4,
};

struct AccentPolicy {
  DWORD accent_state;
  DWORD accent_flags;
  DWORD gradient_color;
  DWORD animation_id;
};

struct WindowCompositionAttribData {
  WindowCompositionAttrib attrib;
  PVOID pv_data;
  SIZE_T cb_data;
};

using SetWindowCompositionAttributeFn =
    BOOL(WINAPI*)(HWND, WindowCompositionAttribData*);
using RtlGetVersionFn = LONG(WINAPI*)(PRTL_OSVERSIONINFOW);
using CreateDispatcherQueueControllerFn =
    HRESULT(WINAPI*)(DispatcherQueueOptions,
                     ABI::Windows::System::IDispatcherQueueController**);

DWORD GetWindowsBuildNumber() {
  HMODULE ntdll = ::GetModuleHandleW(L"ntdll.dll");
  if (!ntdll) {
    return 0;
  }
  auto rtl_get_version =
      reinterpret_cast<RtlGetVersionFn>(::GetProcAddress(ntdll, "RtlGetVersion"));
  if (!rtl_get_version) {
    return 0;
  }
  RTL_OSVERSIONINFOW info{};
  info.dwOSVersionInfoSize = sizeof(info);
  if (rtl_get_version(&info) == 0) {
    return info.dwBuildNumber;
  }
  return 0;
}

std::string ReadEnvLower(const char* name) {
  char buffer[64]{};
  DWORD len = ::GetEnvironmentVariableA(name, buffer, sizeof(buffer));
  if (len == 0 || len >= sizeof(buffer)) {
    return {};
  }
  std::string value(buffer, len);
  std::transform(value.begin(), value.end(), value.begin(), [](unsigned char c) {
    return static_cast<char>(std::tolower(c));
  });
  return value;
}

BackdropBackend ResolveBackend() {
  const std::string value = ReadEnvLower("LOCALSEND_BACKDROP");
  if (value == "accentblur" || value == "accent" || value == "accent-blur") {
    return BackdropBackend::kAccentBlur;
  }
  if (value == "blurbehind" || value == "blur" || value == "aero") {
    return BackdropBackend::kBlurBehind;
  }
  if (value == "dwm-acrylic" || value == "acrylic") {
    return BackdropBackend::kDwmAcrylic;
  }
  if (value == "mica") {
    return BackdropBackend::kMica;
  }
  if (value == "mica-alt" || value == "micaalt") {
    return BackdropBackend::kMicaAlt;
  }
  if (value == "opaque" || value == "solid" || value == "none") {
    return BackdropBackend::kOpaque;
  }
  return BackdropBackend::kHostBackdrop;
}

void ExtendFrameFull(HWND hwnd) {
  MARGINS margins{-1, -1, -1, -1};
  ::DwmExtendFrameIntoClientArea(hwnd, &margins);
}

void SetSystemBackdropType(HWND hwnd, DWORD build_number, int backdrop_type) {
  if (build_number < 22621) {
    return;
  }
  ::DwmSetWindowAttribute(hwnd, DWMWA_SYSTEMBACKDROP_TYPE, &backdrop_type,
                          sizeof(backdrop_type));
}

void SetUseHostBackdropBrush(HWND hwnd, DWORD build_number, bool enable) {
  if (build_number < 22000) {
    return;
  }
  BOOL value = enable ? TRUE : FALSE;
  ::DwmSetWindowAttribute(hwnd, DWMWA_USE_HOSTBACKDROPBRUSH, &value,
                          sizeof(value));
}

void EnableDwmBlurBehind(HWND hwnd, bool enable) {
  HRGN region = enable ? ::CreateRectRgn(0, 0, -1, -1) : nullptr;
  DWM_BLURBEHIND info{};
  info.dwFlags = enable
                     ? (DWM_BB_ENABLE | DWM_BB_BLURREGION |
                        DWM_BB_TRANSITIONONMAXIMIZED)
                     : DWM_BB_ENABLE;
  info.fEnable = enable ? TRUE : FALSE;
  info.hRgnBlur = region;
  info.fTransitionOnMaximized = enable ? TRUE : FALSE;
  ::DwmEnableBlurBehindWindow(hwnd, &info);
  if (region) {
    ::DeleteObject(region);
  }
}

void SetAccentPolicy(HWND hwnd, DWORD build_number, DWORD state,
                     DWORD gradient_color) {
  if (build_number < 17763) {
    return;
  }
  HMODULE user32 = ::GetModuleHandleW(L"user32.dll");
  if (!user32) {
    return;
  }
  auto set_attr = reinterpret_cast<SetWindowCompositionAttributeFn>(
      ::GetProcAddress(user32, "SetWindowCompositionAttribute"));
  if (!set_attr) {
    return;
  }
  const bool is_acrylic = state == kAccentEnableAcrylicBlurBehind;
  const bool is_uncolored_blur =
      state == kAccentEnableBlurBehind && gradient_color == 0;
  AccentPolicy accent{};
  accent.accent_state = state;
  accent.accent_flags = (is_acrylic || is_uncolored_blur) ? 0 : 2;
  accent.gradient_color = gradient_color;
  accent.animation_id = 0;

  WindowCompositionAttribData data{};
  data.attrib = kWcaAccentPolicy;
  data.pv_data = &accent;
  data.cb_data = sizeof(accent);
  set_attr(hwnd, &data);
}

void SetForceActiveWindowAppearance(HWND hwnd, DWORD build_number,
                                    bool enable) {
  if (build_number < 17763) {
    return;
  }
  HMODULE user32 = ::GetModuleHandleW(L"user32.dll");
  if (!user32) {
    return;
  }
  auto set_attr = reinterpret_cast<SetWindowCompositionAttributeFn>(
      ::GetProcAddress(user32, "SetWindowCompositionAttribute"));
  if (!set_attr) {
    return;
  }
  BOOL value = enable ? TRUE : FALSE;
  WindowCompositionAttribData data{};
  data.attrib = kWcaForceActiveWindowAppearance;
  data.pv_data = &value;
  data.cb_data = sizeof(value);
  set_attr(hwnd, &data);
}

// Smoked obsidian glass tint used when falling back to AccentBlurBehind
// (ABGR byte order: alpha 0x24, blue 0x10, green 0x0E, red 0x0E).
constexpr DWORD kObsidianAccentColor =
    0x0E | (0x0E << 8) | (0x10 << 16) | (0x24 << 24);

void ApplyAccentBlur(HWND hwnd, DWORD build_number, DWORD state,
                     DWORD gradient_color) {
  SetSystemBackdropType(hwnd, build_number, 0);
  ExtendFrameFull(hwnd);
  EnableDwmBlurBehind(hwnd, true);
  SetAccentPolicy(hwnd, build_number, state, gradient_color);
}

bool EnsureDispatcherQueue() {
  try {
    if (winrt::Windows::System::DispatcherQueue::GetForCurrentThread()) {
      return true;
    }
  } catch (...) {
  }

  // Keep the controller alive for the thread lifetime so WinRT Compositor
  // objects remain valid across window recreation (mirrors Argus).
  thread_local winrt::Windows::System::DispatcherQueueController
      thread_dispatcher{nullptr};
  if (thread_dispatcher) {
    return true;
  }

  HMODULE core_messaging = ::LoadLibraryW(L"CoreMessaging.dll");
  if (!core_messaging) {
    return false;
  }
  auto create_fn = reinterpret_cast<CreateDispatcherQueueControllerFn>(
      ::GetProcAddress(core_messaging, "CreateDispatcherQueueController"));
  if (!create_fn) {
    return false;
  }

  DispatcherQueueOptions options{};
  options.dwSize = sizeof(DispatcherQueueOptions);
  options.threadType = DQTYPE_THREAD_CURRENT;
  options.apartmentType = DQTAT_COM_NONE;

  ABI::Windows::System::IDispatcherQueueController* raw_controller = nullptr;
  HRESULT hr = create_fn(options, &raw_controller);
  if (FAILED(hr) || !raw_controller) {
    return false;
  }
  thread_dispatcher = winrt::Windows::System::DispatcherQueueController{
      raw_controller, winrt::take_ownership_from_abi};
  return true;
}

bool IsLiquidGlassBackend(BackdropBackend backend) {
  return backend == BackdropBackend::kHostBackdrop ||
         backend == BackdropBackend::kAccentBlur ||
         backend == BackdropBackend::kBlurBehind ||
         backend == BackdropBackend::kDwmAcrylic;
}

}  // namespace

struct LiquidGlassBackdrop::Impl {
  DWORD build_number = GetWindowsBuildNumber();
  bool has_theme_override = false;
  bool last_dark = true;
  winrt::Windows::UI::Composition::Compositor compositor{nullptr};
  winrt::Windows::UI::Composition::Desktop::DesktopWindowTarget target{nullptr};
  winrt::Windows::UI::Composition::ContainerVisual root{nullptr};

  void ReleaseHostBackdrop(HWND hwnd) {
    if (target) {
      try {
        target.Root(nullptr);
      } catch (...) {
      }
      target = nullptr;
    }
    root = nullptr;
    compositor = nullptr;
    if (hwnd) {
      SetUseHostBackdropBrush(hwnd, build_number, false);
    }
  }

  bool AttachHostBackdrop(HWND hwnd) {
    if (build_number < 22000) {
      return false;
    }
    try {
      SetSystemBackdropType(hwnd, build_number, 0);
      SetAccentPolicy(hwnd, build_number, kAccentDisabled, 0);

      BOOL enable = TRUE;
      if (FAILED(::DwmSetWindowAttribute(hwnd, DWMWA_USE_HOSTBACKDROPBRUSH,
                                         &enable, sizeof(enable)))) {
        return false;
      }
      ExtendFrameFull(hwnd);
      EnableDwmBlurBehind(hwnd, false);

      if (!EnsureDispatcherQueue()) {
        return false;
      }

      compositor = winrt::Windows::UI::Composition::Compositor();
      auto interop =
          compositor.as<ABI::Windows::UI::Composition::Desktop::
                            ICompositorDesktopInterop>();

      ABI::Windows::UI::Composition::Desktop::IDesktopWindowTarget* raw_target =
          nullptr;
      if (FAILED(interop->CreateDesktopWindowTarget(hwnd, FALSE, &raw_target)) ||
          !raw_target) {
        ReleaseHostBackdrop(hwnd);
        return false;
      }
      target = winrt::Windows::UI::Composition::Desktop::DesktopWindowTarget{
          raw_target, winrt::take_ownership_from_abi};

      root = compositor.CreateContainerVisual();
      RECT rect{};
      float width = 1.0f;
      float height = 1.0f;
      if (::GetClientRect(hwnd, &rect)) {
        width = static_cast<float>((std::max)(1L, rect.right - rect.left));
        height = static_cast<float>((std::max)(1L, rect.bottom - rect.top));
      }
      root.Size({width, height});

      auto sprite = compositor.CreateSpriteVisual();
      sprite.RelativeSizeAdjustment({1.0f, 1.0f});
      auto brush = compositor.CreateHostBackdropBrush();
      sprite.Brush(brush);

      root.Children().InsertAtBottom(sprite);
      target.Root(root);
      return true;
    } catch (...) {
      ReleaseHostBackdrop(hwnd);
      return false;
    }
  }
};

LiquidGlassBackdrop::LiquidGlassBackdrop() : impl_(std::make_unique<Impl>()) {}

LiquidGlassBackdrop::~LiquidGlassBackdrop() = default;

bool LiquidGlassBackdrop::Apply(HWND hwnd, bool enabled, bool dark) {
  if (!hwnd || !impl_) {
    return false;
  }

  impl_->has_theme_override = enabled;
  impl_->last_dark = dark;

  BOOL dark_attr = dark ? TRUE : FALSE;
  ::DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark_attr,
                          sizeof(dark_attr));

  if (impl_->build_number >= 22000) {
    DWORD round = DWMWCP_ROUND;
    ::DwmSetWindowAttribute(hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, &round,
                            sizeof(round));
  }

  const BackdropBackend backend = ResolveBackend();

  // Match Argus: apply smoked obsidian / light frosted DWM border only on
  // LiquidGlass backends; restore default border on Mica/MicaAlt/Opaque.
  if (impl_->build_number >= 22000) {
    DWORD border_color = DWMWA_COLOR_DEFAULT;
    if (enabled && IsLiquidGlassBackend(backend)) {
      // COLORREF byte order is 0x00BBGGRR.
      border_color = dark ? 0x00383434 : 0x00D8D4D4;
    }
    ::DwmSetWindowAttribute(hwnd, DWMWA_BORDER_COLOR, &border_color,
                            sizeof(border_color));
  }

  if (!enabled) {
    Clear(hwnd);
    return false;
  }

  bool translucent_attached = false;

  switch (backend) {
    case BackdropBackend::kHostBackdrop:
      SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
      if (impl_->target || impl_->AttachHostBackdrop(hwnd)) {
        translucent_attached = true;
      } else if (impl_->build_number >= 17763) {
        ApplyAccentBlur(hwnd, impl_->build_number,
                        kAccentEnableAcrylicBlurBehind, kObsidianAccentColor);
        translucent_attached = true;
      }
      break;
    case BackdropBackend::kAccentBlur:
      impl_->ReleaseHostBackdrop(hwnd);
      SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
      if (impl_->build_number >= 17763) {
        ApplyAccentBlur(hwnd, impl_->build_number,
                        kAccentEnableAcrylicBlurBehind, kObsidianAccentColor);
        translucent_attached = true;
      }
      break;
    case BackdropBackend::kBlurBehind:
      impl_->ReleaseHostBackdrop(hwnd);
      SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
      if (impl_->build_number >= 17763) {
        ApplyAccentBlur(hwnd, impl_->build_number, kAccentEnableBlurBehind, 0);
        translucent_attached = true;
      }
      break;
    case BackdropBackend::kDwmAcrylic:
      impl_->ReleaseHostBackdrop(hwnd);
      EnableDwmBlurBehind(hwnd, false);
      if (impl_->build_number >= 22621) {
        ExtendFrameFull(hwnd);
        SetSystemBackdropType(hwnd, impl_->build_number, 3);
        SetForceActiveWindowAppearance(hwnd, impl_->build_number, true);
        translucent_attached = true;
      } else if (impl_->build_number >= 17763) {
        SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
        ApplyAccentBlur(hwnd, impl_->build_number,
                        kAccentEnableAcrylicBlurBehind, kObsidianAccentColor);
        translucent_attached = true;
      }
      break;
    case BackdropBackend::kMica:
      impl_->ReleaseHostBackdrop(hwnd);
      EnableDwmBlurBehind(hwnd, false);
      if (impl_->build_number >= 22621) {
        ExtendFrameFull(hwnd);
        SetSystemBackdropType(hwnd, impl_->build_number, 2);
        SetForceActiveWindowAppearance(hwnd, impl_->build_number, true);
        translucent_attached = true;
      } else {
        SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
      }
      break;
    case BackdropBackend::kMicaAlt:
      impl_->ReleaseHostBackdrop(hwnd);
      EnableDwmBlurBehind(hwnd, false);
      if (impl_->build_number >= 22621) {
        ExtendFrameFull(hwnd);
        SetSystemBackdropType(hwnd, impl_->build_number, 4);
        SetForceActiveWindowAppearance(hwnd, impl_->build_number, true);
        translucent_attached = true;
      } else {
        SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
      }
      break;
    case BackdropBackend::kOpaque:
      Clear(hwnd);
      translucent_attached = false;
      break;
  }

  // Flutter's standard Windows runner child HWND renders an opaque swap chain
  // unless transparent composition is enabled on the engine surface. Only tell
  // Dart to drop its atmospheric obsidian/frosted canvas when explicitly opted
  // in via `LOCALSEND_NATIVE_BACKDROP=1`.
  const std::string opt_in = ReadEnvLower("LOCALSEND_NATIVE_BACKDROP");
  return translucent_attached && (opt_in == "1" || opt_in == "true");
}

void LiquidGlassBackdrop::ReapplyImmersiveDarkMode(HWND hwnd) {
  if (!hwnd || !impl_ || !impl_->has_theme_override) {
    return;
  }
  BOOL dark_attr = impl_->last_dark ? TRUE : FALSE;
  ::DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark_attr,
                          sizeof(dark_attr));
}

void LiquidGlassBackdrop::Resize(int width, int height) {
  if (!impl_ || !impl_->root) {
    return;
  }
  try {
    impl_->root.Size({static_cast<float>((std::max)(1, width)),
                      static_cast<float>((std::max)(1, height))});
  } catch (...) {
  }
}

void LiquidGlassBackdrop::Clear(HWND hwnd) {
  if (!impl_) {
    return;
  }
  impl_->ReleaseHostBackdrop(hwnd);
  if (hwnd) {
    SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
    EnableDwmBlurBehind(hwnd, false);
    SetSystemBackdropType(hwnd, impl_->build_number, 0);
    SetAccentPolicy(hwnd, impl_->build_number, kAccentDisabled, 0);
  }
}
