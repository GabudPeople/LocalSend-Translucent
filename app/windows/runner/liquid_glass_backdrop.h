#ifndef RUNNER_LIQUID_GLASS_BACKDROP_H_
#define RUNNER_LIQUID_GLASS_BACKDROP_H_

#include <windows.h>

#include <memory>

// Applies Argus-inspired LiquidGlass DWM styling and Windows 11
// `HostBackdropBrush` (with AccentBlurBehind / BlurBehind / DWM Acrylic /
// Mica / MicaAlt / Opaque fallbacks selectable via `LOCALSEND_BACKDROP`).
class LiquidGlassBackdrop {
 public:
  LiquidGlassBackdrop();
  ~LiquidGlassBackdrop();

  LiquidGlassBackdrop(const LiquidGlassBackdrop&) = delete;
  LiquidGlassBackdrop& operator=(const LiquidGlassBackdrop&) = delete;

  // Applies or clears the native backdrop and DWM frame styling on |hwnd|.
  // Uses a separate click-through underlay HWND behind Flutter for Windows 11
  // `HostBackdropBrush` so a `DesktopWindowTarget` never occludes `FLUTTERVIEW`.
  // Returns true when a translucent OS backdrop is actively shown behind Flutter.
  bool Apply(HWND hwnd, bool enabled, bool dark, double blur = 18.0);

  // Updates the Gaussian blur / opacity curve on the active underlay backdrop.
  // Returns true when live blur adjustment is supported by the active backend.
  bool SetBlur(double blur);

  // Keeps the underlay HWND aligned and z-ordered directly behind |hwnd|, or
  // hides it when |hwnd| is minimized, hidden, or |force_hide| is true.
  void UpdateBounds(HWND hwnd, bool force_hide = false);

  // Re-applies dark/light mode, caption, text, and border colors after DWM
  // colorization notifications so OS registry updates don't override them.
  void ReapplyTheme(HWND hwnd);

  // Releases WinRT composition objects and destroys the underlay HWND.
  void Clear(HWND hwnd);

 private:
  struct Impl;
  std::unique_ptr<Impl> impl_;
};

#endif  // RUNNER_LIQUID_GLASS_BACKDROP_H_
