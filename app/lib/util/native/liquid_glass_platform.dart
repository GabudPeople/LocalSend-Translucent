import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges Flutter's LiquidGlass theme to native desktop window backdrop APIs
/// (Windows 11 click-through `HostBackdropBrush` underlay with live Gaussian
/// frost blur, `DWMWA_WINDOW_CORNER_PREFERENCE`, `DWMWA_BORDER_COLOR`, and
/// `DWMWA_CAPTION_COLOR`).
///
/// Returns `true` when the native host confirms a transparent window surface is
/// actively rendering the OS backdrop behind Flutter.
class LiquidGlassPlatform {
  static const _channel = MethodChannel('org.localsend.localsend_app/liquid_glass');

  static bool _nativeBackdropActive = false;
  static bool _nativeBlurAdjustable = true;

  /// Whether the native OS backdrop is visibly composited behind Flutter.
  static bool get nativeBackdropActive => _nativeBackdropActive;

  /// Whether the active backend supports live adjustment via the blur slider.
  static bool get nativeBlurAdjustable => _nativeBlurAdjustable;

  /// Applies or clears the native LiquidGlass backdrop on supported platforms.
  static Future<bool> apply({
    required bool enabled,
    required bool dark,
    double blur = 18.0,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      _nativeBackdropActive = false;
      _nativeBlurAdjustable = true;
      return false;
    }

    try {
      final result = await _channel.invokeMethod<bool>(
        'apply',
        <String, dynamic>{
          'enabled': enabled,
          'dark': dark,
          'blur': blur,
        },
      );
      _nativeBackdropActive = result ?? false;
      if (enabled && _nativeBackdropActive) {
        _nativeBlurAdjustable = await _invokeSetBlur(blur);
      } else {
        _nativeBlurAdjustable = true;
      }
    } on MissingPluginException {
      _nativeBackdropActive = false;
      _nativeBlurAdjustable = true;
    } on PlatformException {
      _nativeBackdropActive = false;
      _nativeBlurAdjustable = true;
    }

    return _nativeBackdropActive;
  }

  /// Updates the native backdrop blur intensity without re-applying DWM state.
  static Future<bool> setBlur(double blur) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows || !_nativeBackdropActive) {
      return true;
    }
    final handled = await _invokeSetBlur(blur);
    _nativeBlurAdjustable = handled;
    return handled;
  }

  static Future<bool> _invokeSetBlur(double blur) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setBlur',
        <String, dynamic>{'blur': blur},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
