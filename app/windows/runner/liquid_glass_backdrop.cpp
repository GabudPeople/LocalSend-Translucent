#include "liquid_glass_backdrop.h"

#include <DispatcherQueue.h>
#include <d2d1.h>
#include <d2d1effects.h>
#include <dwmapi.h>
#include <windows.graphics.effects.interop.h>
#include <windows.graphics.interop.h>
#include <windows.ui.composition.interop.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.Numerics.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Graphics.Effects.h>
#include <winrt/Windows.Graphics.h>
#include <winrt/Windows.System.h>
#include <winrt/Windows.UI.Composition.Desktop.h>
#include <winrt/Windows.UI.Composition.h>
#include <winrt/base.h>

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cwchar>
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

#ifndef DWMWCP_DONOTROUND
#define DWMWCP_DONOTROUND 1
#endif

#ifndef DWMWCP_ROUND
#define DWMWCP_ROUND 2
#endif

#ifndef DWMWA_BORDER_COLOR
#define DWMWA_BORDER_COLOR 34
#endif

#ifndef DWMWA_CAPTION_COLOR
#define DWMWA_CAPTION_COLOR 35
#endif

#ifndef DWMWA_TEXT_COLOR
#define DWMWA_TEXT_COLOR 36
#endif

#ifndef DWMWA_COLOR_DEFAULT
#define DWMWA_COLOR_DEFAULT 0xFFFFFFFF
#endif

#ifndef DWMWA_SYSTEMBACKDROP_TYPE
#define DWMWA_SYSTEMBACKDROP_TYPE 38
#endif

namespace {

constexpr const wchar_t kBackdropClassName[] = L"LocalSendLiquidGlassBackdrop";
constexpr double kMinBlur = 0.0;
constexpr double kDefaultBlur = 18.0;
constexpr double kMaxBlur = 32.0;

// Smoked obsidian glass tint used when falling back to AccentBlurBehind
// (ABGR byte order: alpha 0x24, blue 0x10, green 0x0E, red 0x0E).
constexpr DWORD kObsidianAccentColor =
    0x0E | (0x0E << 8) | (0x10 << 16) | (0x24 << 24);

// Argus LiquidGlass frame colors in Win32 COLORREF byte order (0x00BBGGRR).
constexpr DWORD kDarkBorderColor = 0x00383434;
constexpr DWORD kLightBorderColor = 0x00D8D4D4;
constexpr DWORD kDarkCaptionColor = 0x00121010;   // #101012 (Argus windowBg)
constexpr DWORD kLightCaptionColor = 0x00F3F3F3;  // #F3F3F3 (Argus windowBg)
constexpr DWORD kDarkTextColor = 0x00F6F2F1;      // #F1F2F6 (Argus ink)
constexpr DWORD kLightTextColor = 0x00221C1B;     // #1B1C22 (Argus ink)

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
using GetDpiForWindowFn = UINT(WINAPI*)(HWND);
using CreateDispatcherQueueControllerFn =
    HRESULT(WINAPI*)(DispatcherQueueOptions,
                     ABI::Windows::System::IDispatcherQueueController**);

class ScopedBoolFlag {
 public:
  explicit ScopedBoolFlag(bool& flag) : flag_(flag) { flag_ = true; }
  ~ScopedBoolFlag() { flag_ = false; }

 private:
  bool& flag_;
};

// Minimal Gaussian blur effect over HostBackdropBrush without requiring Win2D.
struct FrostBlurEffect
    : winrt::implements<
          FrostBlurEffect,
          winrt::Windows::Graphics::Effects::IGraphicsEffect,
          winrt::Windows::Graphics::Effects::IGraphicsEffectSource,
          ABI::Windows::Graphics::Effects::IGraphicsEffectD2D1Interop> {
  winrt::hstring Name() const { return L"Frost"; }
  void Name(winrt::hstring const&) const {}

  winrt::Windows::Graphics::Effects::IGraphicsEffectSource source{
      winrt::Windows::UI::Composition::CompositionEffectSourceParameter(
          L"Desktop")};

  HRESULT __stdcall GetEffectId(GUID* id) noexcept override {
    if (!id) {
      return E_POINTER;
    }
    *id = CLSID_D2D1GaussianBlur;
    return S_OK;
  }

  HRESULT __stdcall GetNamedPropertyMapping(
      LPCWSTR name,
      UINT* index,
      ABI::Windows::Graphics::Effects::GRAPHICS_EFFECT_PROPERTY_MAPPING*
          mapping) noexcept override {
    if (!name || !index || !mapping) {
      return E_POINTER;
    }
    if (std::wcscmp(name, L"BlurAmount") != 0) {
      return E_INVALIDARG;
    }
    *index = D2D1_GAUSSIANBLUR_PROP_STANDARD_DEVIATION;
    *mapping = ABI::Windows::Graphics::Effects::
        GRAPHICS_EFFECT_PROPERTY_MAPPING_DIRECT;
    return S_OK;
  }

  HRESULT __stdcall GetPropertyCount(UINT* count) noexcept override {
    if (!count) {
      return E_POINTER;
    }
    *count = 3;
    return S_OK;
  }

  HRESULT __stdcall GetProperty(
      UINT index,
      ABI::Windows::Foundation::IPropertyValue** value) noexcept override {
    if (!value) {
      return E_POINTER;
    }
    *value = nullptr;
    try {
      winrt::Windows::Foundation::IInspectable boxed{nullptr};
      using winrt::Windows::Foundation::PropertyValue;
      switch (index) {
        case 0:
          boxed = PropertyValue::CreateSingle(0.0f);
          break;
        case 1:
          boxed = PropertyValue::CreateUInt32(
              D2D1_GAUSSIANBLUR_OPTIMIZATION_BALANCED);
          break;
        case 2:
          boxed = PropertyValue::CreateUInt32(D2D1_BORDER_MODE_HARD);
          break;
        default:
          return E_INVALIDARG;
      }
      boxed.as<ABI::Windows::Foundation::IPropertyValue>().copy_to(value);
      return S_OK;
    } catch (...) {
      return winrt::to_hresult();
    }
  }

  HRESULT __stdcall GetSource(
      UINT index,
      ABI::Windows::Graphics::Effects::IGraphicsEffectSource** result) noexcept
      override {
    if (!result) {
      return E_POINTER;
    }
    *result = nullptr;
    if (index != 0) {
      return E_INVALIDARG;
    }
    source.as<ABI::Windows::Graphics::Effects::IGraphicsEffectSource>()
        .copy_to(result);
    return S_OK;
  }

  HRESULT __stdcall GetSourceCount(UINT* count) noexcept override {
    if (!count) {
      return E_POINTER;
    }
    *count = 1;
    return S_OK;
  }
};

class PathGeometrySource
    : public winrt::implements<PathGeometrySource,
                               winrt::Windows::Graphics::IGeometrySource2D,
                               ABI::Windows::Graphics::IGeometrySource2DInterop> {
 public:
  explicit PathGeometrySource(winrt::com_ptr<ID2D1PathGeometry> geometry)
      : geometry_(std::move(geometry)) {}

  HRESULT __stdcall GetGeometry(ID2D1Geometry** value) noexcept override {
    if (!value) {
      return E_POINTER;
    }
    return geometry_->QueryInterface(__uuidof(ID2D1Geometry),
                                     reinterpret_cast<void**>(value));
  }

  HRESULT __stdcall TryGetGeometryUsingFactory(
      ID2D1Factory*,
      ID2D1Geometry** value) noexcept override {
    if (!value) {
      return E_POINTER;
    }
    *value = nullptr;
    return S_OK;
  }

 private:
  winrt::com_ptr<ID2D1PathGeometry> geometry_;
};

LRESULT CALLBACK BackdropWndProc(HWND window,
                                 UINT message,
                                 WPARAM wparam,
                                 LPARAM lparam) {
  if (message == WM_NCHITTEST) {
    return HTTRANSPARENT;
  }
  if (message == WM_MOUSEACTIVATE) {
    return MA_NOACTIVATE;
  }
  if (message == WM_ERASEBKGND) {
    return 1;
  }
  return ::DefWindowProcW(window, message, wparam, lparam);
}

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

UINT QueryWindowDpi(HWND hwnd) {
  HMODULE user32 = ::GetModuleHandleW(L"user32.dll");
  if (user32) {
    auto get_dpi = reinterpret_cast<GetDpiForWindowFn>(
        ::GetProcAddress(user32, "GetDpiForWindow"));
    if (get_dpi) {
      const UINT dpi = get_dpi(hwnd);
      if (dpi > 0) {
        return dpi;
      }
    }
  }
  return 96;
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

bool IsLiquidGlassBackend(BackdropBackend backend) {
  return backend == BackdropBackend::kHostBackdrop ||
         backend == BackdropBackend::kAccentBlur ||
         backend == BackdropBackend::kBlurBehind ||
         backend == BackdropBackend::kDwmAcrylic;
}

void ExtendFrameFull(HWND hwnd) {
  MARGINS margins{-1, -1, -1, -1};
  ::DwmExtendFrameIntoClientArea(hwnd, &margins);
}

void ResetFrameMargins(HWND hwnd) {
  MARGINS margins{0, 0, 0, 0};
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

void SetAccentPolicy(HWND hwnd,
                     DWORD build_number,
                     DWORD state,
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

void SetForceActiveWindowAppearance(HWND hwnd,
                                    DWORD build_number,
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

void ApplyAccentBlur(HWND hwnd,
                     DWORD build_number,
                     DWORD state,
                     DWORD gradient_color) {
  SetSystemBackdropType(hwnd, build_number, 0);
  ExtendFrameFull(hwnd);
  EnableDwmBlurBehind(hwnd, true);
  SetAccentPolicy(hwnd, build_number, state, gradient_color);
}

void ApplyFrameColors(HWND hwnd,
                      DWORD build_number,
                      bool enabled,
                      bool dark,
                      BackdropBackend backend) {
  if (build_number < 22000) {
    return;
  }
  DWORD border_color = DWMWA_COLOR_DEFAULT;
  DWORD caption_color = DWMWA_COLOR_DEFAULT;
  DWORD text_color = DWMWA_COLOR_DEFAULT;
  if (enabled && IsLiquidGlassBackend(backend)) {
    border_color = dark ? kDarkBorderColor : kLightBorderColor;
    caption_color = dark ? kDarkCaptionColor : kLightCaptionColor;
    text_color = dark ? kDarkTextColor : kLightTextColor;
  }
  ::DwmSetWindowAttribute(hwnd, DWMWA_BORDER_COLOR, &border_color,
                          sizeof(border_color));
  ::DwmSetWindowAttribute(hwnd, DWMWA_CAPTION_COLOR, &caption_color,
                          sizeof(caption_color));
  ::DwmSetWindowAttribute(hwnd, DWMWA_TEXT_COLOR, &text_color,
                          sizeof(text_color));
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

double ClampBlur(double blur) {
  if (!std::isfinite(blur)) {
    return kDefaultBlur;
  }
  return std::clamp(blur, kMinBlur, kMaxBlur);
}

bool RegisterBackdropClass() {
  WNDCLASSW wc{};
  wc.lpfnWndProc = BackdropWndProc;
  wc.hInstance = ::GetModuleHandleW(nullptr);
  wc.lpszClassName = kBackdropClassName;
  if (::RegisterClassW(&wc) != 0) {
    return true;
  }
  return ::GetLastError() == ERROR_CLASS_ALREADY_EXISTS;
}

}  // namespace

struct LiquidGlassBackdrop::Impl {
  DWORD build_number = GetWindowsBuildNumber();
  bool has_theme_override = false;
  bool last_dark = true;
  double last_blur = kDefaultBlur;
  BackdropBackend last_backend = BackdropBackend::kHostBackdrop;
  bool updating_bounds = false;

  int last_clip_width = -1;
  int last_clip_height = -1;
  float last_clip_radius = -1.0f;

  HWND backdrop_hwnd = nullptr;
  winrt::com_ptr<ID2D1Factory> d2d_factory;
  winrt::Windows::UI::Composition::Compositor compositor{nullptr};
  winrt::Windows::UI::Composition::Desktop::DesktopWindowTarget target{nullptr};
  winrt::Windows::UI::Composition::SpriteVisual visual{nullptr};
  winrt::Windows::UI::Composition::CompositionEffectBrush blur_brush{nullptr};

  void ReleaseHostBackdrop(HWND parent_hwnd) {
    if (target) {
      try {
        target.Root(nullptr);
        target.Close();
      } catch (...) {
      }
      target = nullptr;
    }
    blur_brush = nullptr;
    visual = nullptr;
    compositor = nullptr;
    d2d_factory = nullptr;
    last_clip_width = -1;
    last_clip_height = -1;
    last_clip_radius = -1.0f;

    if (backdrop_hwnd) {
      SetUseHostBackdropBrush(backdrop_hwnd, build_number, false);
      ::DestroyWindow(backdrop_hwnd);
      backdrop_hwnd = nullptr;
    }
    if (parent_hwnd) {
      SetUseHostBackdropBrush(parent_hwnd, build_number, false);
    }
  }

  void ApplyBlurValue(double blur) {
    last_blur = ClampBlur(blur);
    if (!visual) {
      return;
    }

    // Match untouched Argus HostBackdropBrush at the default 18.0 slider value:
    // - 0..18 smoothly blends the HostBackdropBrush layer in (0 = crystal clear)
    // - 18..32 keeps opacity at 1.0 and ramps extra Gaussian frost on top.
    float opacity = 1.0f;
    float extra_sigma = 0.0f;
    if (last_blur <= kDefaultBlur) {
      const float mix =
          static_cast<float>(last_blur / kDefaultBlur);
      opacity = mix * mix * (3.0f - 2.0f * mix);
    } else {
      extra_sigma =
          static_cast<float>((last_blur - kDefaultBlur) * (18.0 / 14.0));
    }

    try {
      visual.Opacity(opacity);
      if (blur_brush) {
        blur_brush.Properties().InsertScalar(L"Frost.BlurAmount", extra_sigma);
      }
    } catch (...) {
    }
  }

  void UpdateClip(HWND app_hwnd, int width, int height) {
    if (!visual || !compositor) {
      return;
    }
    const bool zoomed = ::IsZoomed(app_hwnd) != 0;
    const float radius =
        zoomed
            ? 0.0f
            : (std::min)(
                  static_cast<float>(8.0 * QueryWindowDpi(app_hwnd) / 96.0),
                  static_cast<float>((std::min)(width, height)) * 0.5f);

    if (width == last_clip_width && height == last_clip_height &&
        std::fabs(radius - last_clip_radius) < 0.01f) {
      return;
    }

    last_clip_width = width;
    last_clip_height = height;
    last_clip_radius = radius;

    try {
      if (radius <= 0.0f || !d2d_factory) {
        visual.Clip(nullptr);
        return;
      }

      const float w = static_cast<float>(width);
      const float h = static_cast<float>(height);
      winrt::com_ptr<ID2D1PathGeometry> path;
      winrt::check_hresult(d2d_factory->CreatePathGeometry(path.put()));
      winrt::com_ptr<ID2D1GeometrySink> sink;
      winrt::check_hresult(path->Open(sink.put()));
      sink->SetFillMode(D2D1_FILL_MODE_WINDING);
      sink->BeginFigure(D2D1::Point2F(0.0f, 0.0f), D2D1_FIGURE_BEGIN_FILLED);
      sink->AddLine(D2D1::Point2F(w, 0.0f));
      sink->AddLine(D2D1::Point2F(w, h - radius));
      sink->AddArc(D2D1::ArcSegment(
          D2D1::Point2F(w - radius, h), D2D1::SizeF(radius, radius), 0.0f,
          D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
      sink->AddLine(D2D1::Point2F(radius, h));
      sink->AddArc(D2D1::ArcSegment(
          D2D1::Point2F(0.0f, h - radius), D2D1::SizeF(radius, radius), 0.0f,
          D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
      sink->EndFigure(D2D1_FIGURE_END_CLOSED);
      winrt::check_hresult(sink->Close());

      auto comp_path = compositor.CreatePathGeometry();
      comp_path.Path(winrt::Windows::UI::Composition::CompositionPath(
          winrt::make<PathGeometrySource>(std::move(path))));
      visual.Clip(compositor.CreateGeometricClip(comp_path));
    } catch (...) {
      try {
        visual.Clip(nullptr);
      } catch (...) {
      }
    }
  }

  void SyncBounds(HWND app_hwnd, bool force_hide) {
    if (!app_hwnd || !backdrop_hwnd || updating_bounds) {
      return;
    }
    ScopedBoolFlag guard(updating_bounds);

    RECT client{};
    POINT origin{};
    if (force_hide || !::IsWindowVisible(app_hwnd) || ::IsIconic(app_hwnd) ||
        !::GetClientRect(app_hwnd, &client) ||
        !::ClientToScreen(app_hwnd, &origin)) {
      ::ShowWindow(backdrop_hwnd, SW_HIDE);
      return;
    }

    const int width = static_cast<int>(client.right - client.left);
    const int height = static_cast<int>(client.bottom - client.top);
    if (width <= 0 || height <= 0) {
      ::ShowWindow(backdrop_hwnd, SW_HIDE);
      return;
    }

    // Match topmost band so SetWindowPos(backdrop_hwnd, app_hwnd, ...) keeps
    // the underlay immediately beneath LocalSend when Always-on-Top is toggled.
    const bool app_topmost =
        (::GetWindowLongPtrW(app_hwnd, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
    const bool backdrop_topmost =
        (::GetWindowLongPtrW(backdrop_hwnd, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
    if (app_topmost != backdrop_topmost) {
      ::SetWindowPos(backdrop_hwnd,
                     app_topmost ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE |
                         SWP_NOOWNERZORDER);
    }

    ::SetWindowPos(backdrop_hwnd, app_hwnd, origin.x, origin.y, width, height,
                   SWP_NOACTIVATE | SWP_SHOWWINDOW | SWP_NOOWNERZORDER);
    UpdateClip(app_hwnd, width, height);
  }

  bool AttachHostBackdrop(HWND app_hwnd, double blur) {
    if (build_number < 22000) {
      return false;
    }
    try {
      if (!EnsureDispatcherQueue() || !RegisterBackdropClass()) {
        return false;
      }

      // Host the DesktopWindowTarget on a separate unowned underlay window
      // immediately behind Flutter. Attaching it to the parent Flutter HWND
      // occludes the FLUTTERVIEW child swap chain.
      backdrop_hwnd = ::CreateWindowExW(
          WS_EX_NOREDIRECTIONBITMAP | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW |
              WS_EX_TRANSPARENT,
          kBackdropClassName, L"", WS_POPUP, 0, 0, 1, 1, nullptr, nullptr,
          ::GetModuleHandleW(nullptr), nullptr);
      if (!backdrop_hwnd) {
        ReleaseHostBackdrop(app_hwnd);
        return false;
      }

      BOOL enable = TRUE;
      if (FAILED(::DwmSetWindowAttribute(
              backdrop_hwnd, DWMWA_USE_HOSTBACKDROPBRUSH, &enable,
              sizeof(enable)))) {
        ReleaseHostBackdrop(app_hwnd);
        return false;
      }
      DWORD no_round = DWMWCP_DONOTROUND;
      ::DwmSetWindowAttribute(backdrop_hwnd, DWMWA_WINDOW_CORNER_PREFERENCE,
                              &no_round, sizeof(no_round));

      compositor = winrt::Windows::UI::Composition::Compositor();
      auto interop =
          compositor.as<ABI::Windows::UI::Composition::Desktop::
                            ICompositorDesktopInterop>();
      ABI::Windows::UI::Composition::Desktop::IDesktopWindowTarget* raw_target =
          nullptr;
      if (FAILED(interop->CreateDesktopWindowTarget(backdrop_hwnd, FALSE,
                                                    &raw_target)) ||
          !raw_target) {
        ReleaseHostBackdrop(app_hwnd);
        return false;
      }
      target = winrt::Windows::UI::Composition::Desktop::DesktopWindowTarget{
          raw_target, winrt::take_ownership_from_abi};

      ::D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, d2d_factory.put());

      visual = compositor.CreateSpriteVisual();
      visual.RelativeSizeAdjustment({1.0f, 1.0f});
      try {
        auto factory = compositor.CreateEffectFactory(
            winrt::make<FrostBlurEffect>(), {L"Frost.BlurAmount"});
        auto effect_brush = factory.CreateBrush();
        effect_brush.SetSourceParameter(L"Desktop",
                                        compositor.CreateHostBackdropBrush());
        visual.Brush(effect_brush);
        blur_brush = effect_brush;
      } catch (...) {
        blur_brush = nullptr;
        visual.Brush(compositor.CreateHostBackdropBrush());
      }

      target.Root(visual);
      ApplyBlurValue(blur);

      // Make Flutter's host window per-pixel transparent without attaching any
      // composition target to it (matches flutter_acrylic WindowEffect.transparent).
      SetSystemBackdropType(app_hwnd, build_number, 0);
      EnableDwmBlurBehind(app_hwnd, false);
      ResetFrameMargins(app_hwnd);
      SetAccentPolicy(app_hwnd, build_number, kAccentDisabled, 0);
      SetAccentPolicy(app_hwnd, build_number, kAccentEnableTransparentGradient,
                      0);

      SyncBounds(app_hwnd, false);
      return true;
    } catch (...) {
      ReleaseHostBackdrop(app_hwnd);
      return false;
    }
  }
};

LiquidGlassBackdrop::LiquidGlassBackdrop() : impl_(std::make_unique<Impl>()) {}

LiquidGlassBackdrop::~LiquidGlassBackdrop() = default;

bool LiquidGlassBackdrop::Apply(HWND hwnd,
                                bool enabled,
                                bool dark,
                                double blur) {
  if (!hwnd || !impl_) {
    return false;
  }

  const BackdropBackend backend = ResolveBackend();
  impl_->has_theme_override = enabled;
  impl_->last_dark = dark;
  impl_->last_blur = ClampBlur(blur);
  impl_->last_backend = backend;

  BOOL dark_attr = dark ? TRUE : FALSE;
  ::DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark_attr,
                          sizeof(dark_attr));

  if (impl_->build_number >= 22000) {
    DWORD round = DWMWCP_ROUND;
    ::DwmSetWindowAttribute(hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, &round,
                            sizeof(round));
  }

  ApplyFrameColors(hwnd, impl_->build_number, enabled, dark, backend);

  if (!enabled) {
    Clear(hwnd);
    return false;
  }

  bool translucent_attached = false;

  switch (backend) {
    case BackdropBackend::kHostBackdrop:
      SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
      if (impl_->backdrop_hwnd && impl_->target) {
        impl_->ApplyBlurValue(blur);
        impl_->SyncBounds(hwnd, false);
        translucent_attached = true;
      } else if (impl_->AttachHostBackdrop(hwnd, blur)) {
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

  return translucent_attached;
}

bool LiquidGlassBackdrop::SetBlur(double blur) {
  if (!impl_ || !impl_->backdrop_hwnd || !impl_->visual) {
    return false;
  }
  impl_->ApplyBlurValue(blur);
  return true;
}

void LiquidGlassBackdrop::UpdateBounds(HWND hwnd, bool force_hide) {
  if (!impl_) {
    return;
  }
  impl_->SyncBounds(hwnd, force_hide);
}

void LiquidGlassBackdrop::ReapplyTheme(HWND hwnd) {
  if (!hwnd || !impl_ || !impl_->has_theme_override) {
    return;
  }
  BOOL dark_attr = impl_->last_dark ? TRUE : FALSE;
  ::DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark_attr,
                          sizeof(dark_attr));
  ApplyFrameColors(hwnd, impl_->build_number, true, impl_->last_dark,
                   impl_->last_backend);
}

void LiquidGlassBackdrop::Clear(HWND hwnd) {
  if (!impl_) {
    return;
  }
  impl_->ReleaseHostBackdrop(hwnd);
  if (hwnd) {
    ApplyFrameColors(hwnd, impl_->build_number, false, impl_->last_dark,
                     impl_->last_backend);
    SetForceActiveWindowAppearance(hwnd, impl_->build_number, false);
    EnableDwmBlurBehind(hwnd, false);
    SetSystemBackdropType(hwnd, impl_->build_number, 0);
    ResetFrameMargins(hwnd);
    SetAccentPolicy(hwnd, impl_->build_number, kAccentDisabled, 0);
  }
}
