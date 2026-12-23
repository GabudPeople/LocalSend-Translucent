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
  // Returns true only when native transparent composition is explicitly opted
  // in (`LOCALSEND_NATIVE_BACKDROP=1`) and a translucent backdrop succeeded.
  bool Apply(HWND hwnd, bool enabled, bool dark);

  // Resizes the WinRT HostBackdropBrush root visual if active.
  void Resize(int width, int height);

  // Re-applies the app's dark/light caption preference after DWM colorization
  // notifications so OS registry updates don't override the in-app theme.
  void ReapplyImmersiveDarkMode(HWND hwnd);

  // Releases WinRT composition objects before window destruction.
  void Clear(HWND hwnd);

 private:
  struct Impl;
  std::unique_ptr<Impl> impl_;
};

#endif  // RUNNER_LIQUID_GLASS_BACKDROP_H_
