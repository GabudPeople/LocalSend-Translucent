import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges Flutter's LiquidGlass theme to native desktop window backdrop APIs
/// (e.g. Windows 11 `HostBackdropBrush`, `DWMWA_WINDOW_CORNER_PREFERENCE`, and
/// `DWMWA_BORDER_COLOR`).
///
/// Returns `true` only when the native host confirms a transparent window
/// surface is actively rendering the OS backdrop behind Flutter.
class LiquidGlassPlatform {
  static const _channel = MethodChannel('org.localsend.localsend_app/liquid_glass');

  static bool _nativeBackdropActive = false;

  /// Whether the native OS backdrop is visibly composited behind Flutter.
  static bool get nativeBackdropActive => _nativeBackdropActive;

  /// Applies or clears the native LiquidGlass backdrop on supported platforms.
  static Future<bool> apply({required bool enabled, required bool dark}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      _nativeBackdropActive = false;
      return false;
    }

    try {
      final result = await _channel.invokeMethod<bool>(
        'apply',
        <String, dynamic>{
          'enabled': enabled,
          'dark': dark,
        },
      );
      _nativeBackdropActive = result ?? false;
    } on MissingPluginException {
      _nativeBackdropActive = false;
    } on PlatformException {
      _nativeBackdropActive = false;
    }

    return _nativeBackdropActive;
  }
}
