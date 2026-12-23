import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/config/liquid_glass.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/ui/dynamic_colors.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:yaru/yaru.dart' as yaru;

final _borderRadius = BorderRadius.circular(5);

ThemeData getTheme(
  ColorMode colorMode,
  Color customColor,
  Brightness brightness,
  DynamicColors? dynamicColors, {
  required bool isTv,
  double glassBlur = 18.0,
}) {
  final theme = switch (colorMode) {
    ColorMode.yaru => _getYaruTheme(brightness),
    ColorMode.liquidGlass => _getLiquidGlassTheme(brightness, glassBlur: glassBlur),
    _ => _getLocalSendTheme(colorMode, customColor, brightness, dynamicColors),
  };
  return isTv ? _withFocusRing(theme) : theme;
}

String? _resolveFontFamily() {
  // https://github.com/localsend/localsend/issues/52
  if (checkPlatform([TargetPlatform.windows])) {
    return switch (LocaleSettings.currentLocale) {
      AppLocale.ja => 'Yu Gothic UI',
      AppLocale.ko => 'Malgun Gothic',
      AppLocale.zhCn => 'Microsoft YaHei UI',
      AppLocale.zhHk || AppLocale.zhTw => 'Microsoft JhengHei UI',
      _ => 'Segoe UI Variable Display',
    };
  } else if (checkPlatform([TargetPlatform.linux])) {
    return switch (LocaleSettings.currentLocale) {
      AppLocale.ja => 'Noto Sans CJK JP',
      AppLocale.ko => 'Noto Sans CJK KR',
      AppLocale.zhCn => 'Noto Sans CJK SC',
      AppLocale.zhHk || AppLocale.zhTw => 'Noto Sans CJK TC',
      _ => 'Noto Sans',
    };
  } else {
    return null;
  }
}

ThemeData _getLocalSendTheme(ColorMode colorMode, Color customColor, Brightness brightness, DynamicColors? dynamicColors) {
  final colorScheme = _determineColorScheme(colorMode, customColor, brightness, dynamicColors);

  final lightInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: _borderRadius,
  );

  final darkInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: _borderRadius,
  );

  final fontFamily = _resolveFontFamily();

  return ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    // same density on all platforms so desktop matches mobile (defaults to compact on desktop)
    visualDensity: VisualDensity.standard,
    navigationBarTheme: colorScheme.brightness == Brightness.dark
        ? NavigationBarThemeData(
            iconTheme: WidgetStateProperty.all(const IconThemeData(color: Colors.white)),
          )
        : null,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.secondaryContainer,
      border: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      focusedBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      enabledBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: colorScheme.brightness == Brightness.dark ? Colors.white : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
    fontFamily: fontFamily,
  );
}

ThemeData _getLiquidGlassTheme(Brightness brightness, {double glassBlur = 18.0}) {
  final isDark = brightness == Brightness.dark;
  final sigma = glassBlur.clamp(0.0, 32.0);
  final tokens = isDark ? LiquidGlassTokens.dark(blurSigma: sigma) : LiquidGlassTokens.light(blurSigma: sigma);
  final elementRadius = tokens.elementBorderRadius;
  final cardRadius = tokens.cardBorderRadius;

  final baseScheme = ColorScheme.fromSeed(
    seedColor: tokens.accent,
    brightness: brightness,
  );

  final colorScheme = baseScheme.copyWith(
    primary: tokens.accent,
    onPrimary: tokens.onAccent,
    secondary: tokens.accent,
    onSecondary: tokens.onAccent,
    secondaryContainer: tokens.layerStrong,
    onSecondaryContainer: tokens.ink,
    surface: Colors.transparent,
    onSurface: tokens.ink,
    onSurfaceVariant: tokens.ink2,
    surfaceContainerLowest: tokens.glassChart,
    surfaceContainerLow: tokens.glassLayer,
    surfaceContainer: tokens.glassLayer,
    surfaceContainerHigh: tokens.layerStrong,
    surfaceContainerHighest: tokens.controlChecked,
    outline: tokens.strokeStrong,
    outlineVariant: tokens.stroke,
    error: tokens.danger,
    onError: tokens.onDanger,
    surfaceTint: Colors.transparent,
  );

  final inputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: tokens.stroke, width: 1),
    borderRadius: elementRadius,
  );

  final focusedInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: tokens.accent, width: 1.5),
    borderRadius: elementRadius,
  );

  final overlayColor = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.pressed)) return tokens.press;
    if (states.contains(WidgetState.hovered)) return tokens.hoverStrong;
    if (states.contains(WidgetState.focused)) return tokens.hover;
    return null;
  });

  final elementShape = RoundedRectangleBorder(
    borderRadius: elementRadius,
    side: BorderSide(color: tokens.stroke, width: 1),
  );

  final cardShape = RoundedRectangleBorder(
    borderRadius: cardRadius,
    side: BorderSide(color: tokens.stroke, width: 1),
  );

  final flyoutShape = RoundedRectangleBorder(
    borderRadius: cardRadius,
    side: BorderSide(color: tokens.strokeStrong, width: 1),
  );

  final fontFamily = _resolveFontFamily();

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    extensions: [tokens],
    visualDensity: VisualDensity.standard,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: tokens.flyoutSolid,
    cardColor: tokens.glassLayer,
    dividerColor: tokens.stroke,
    hoverColor: tokens.hover,
    splashColor: tokens.hoverStrong,
    highlightColor: tokens.press,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: tokens.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: tokens.glassLayer,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: cardShape,
      clipBehavior: Clip.antiAlias,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.flyoutSolid,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      barrierColor: tokens.scrim,
      shape: flyoutShape,
      titleTextStyle: TextStyle(
        color: tokens.ink,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        fontFamily: fontFamily,
      ),
      contentTextStyle: TextStyle(
        color: tokens.ink2,
        fontSize: 14,
        fontFamily: fontFamily,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: tokens.flyoutSolid,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: flyoutShape,
      textStyle: TextStyle(color: tokens.ink, fontSize: 13, fontFamily: fontFamily),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: tokens.flyoutSolid,
      modalBackgroundColor: tokens.flyoutSolid,
      modalBarrierColor: tokens.scrim,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
        side: BorderSide(color: tokens.strokeStrong, width: 1),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: tokens.flyoutSolid,
      contentTextStyle: TextStyle(color: tokens.ink, fontFamily: fontFamily),
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      shape: flyoutShape,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: tokens.tip,
        borderRadius: elementRadius,
        border: Border.all(color: tokens.strokeStrong, width: 1),
      ),
      textStyle: TextStyle(color: tokens.ink, fontSize: 12, fontFamily: fontFamily),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: tokens.control,
      indicatorShape: elementShape,
      selectedIconTheme: IconThemeData(color: tokens.ink),
      unselectedIconTheme: IconThemeData(color: tokens.ink2),
      selectedLabelTextStyle: TextStyle(color: tokens.ink, fontWeight: FontWeight.w600, fontFamily: fontFamily),
      unselectedLabelTextStyle: TextStyle(color: tokens.ink2, fontFamily: fontFamily),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: tokens.controlChecked,
      indicatorShape: elementShape,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: states.contains(WidgetState.selected) ? tokens.ink : tokens.ink2),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected) ? tokens.ink : tokens.ink2,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.normal,
          fontFamily: fontFamily,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.control,
      hoverColor: tokens.controlHover,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: focusedInputBorder,
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return tokens.control.withValues(alpha: tokens.control.a * 0.5);
          if (states.contains(WidgetState.pressed)) return tokens.press;
          if (states.contains(WidgetState.hovered)) return tokens.controlHover;
          return tokens.control;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return tokens.ink3;
          return tokens.ink;
        }),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return BorderSide(color: tokens.stroke.withValues(alpha: tokens.stroke.a * 0.6));
          return BorderSide(color: tokens.stroke, width: 1);
        }),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: elementRadius)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
        overlayColor: overlayColor,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return tokens.control;
          if (states.contains(WidgetState.pressed)) return tokens.accent.withValues(alpha: 0.85);
          if (states.contains(WidgetState.hovered)) return tokens.accent.withValues(alpha: 0.92);
          return tokens.accent;
        }),
        foregroundColor: WidgetStatePropertyAll(tokens.onAccent),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: elementRadius)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) return tokens.press;
          if (states.contains(WidgetState.hovered)) return tokens.controlHover;
          return tokens.control;
        }),
        foregroundColor: WidgetStatePropertyAll(tokens.ink),
        side: WidgetStatePropertyAll(BorderSide(color: tokens.strokeStrong, width: 1)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: elementRadius)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
        overlayColor: overlayColor,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(tokens.ink),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: elementRadius)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
        overlayColor: overlayColor,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(tokens.ink),
        overlayColor: overlayColor,
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return tokens.accent;
        return tokens.control;
      }),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return tokens.onAccent;
        return tokens.ink2;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return tokens.strokeStrong;
      }),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: tokens.accent,
      linearTrackColor: tokens.control,
      circularTrackColor: tokens.control,
    ),
    dividerTheme: DividerThemeData(
      color: tokens.stroke,
      thickness: 1,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered) || states.contains(WidgetState.dragged)) {
          return tokens.scrollThumbHover;
        }
        return tokens.scrollThumb;
      }),
      radius: const Radius.circular(8),
      thickness: const WidgetStatePropertyAll(6),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: tokens.ink,
      textColor: tokens.ink,
      shape: RoundedRectangleBorder(borderRadius: elementRadius),
    ),
  );
}

Future<void> updateSystemOverlayStyle(BuildContext context) async {
  final brightness = Theme.of(context).brightness;
  await updateSystemOverlayStyleWithBrightness(brightness);
}

Future<void> updateSystemOverlayStyleWithBrightness(Brightness brightness) async {
  if (checkPlatform([TargetPlatform.android])) {
    // See https://github.com/flutter/flutter/issues/90098
    final darkMode = brightness == Brightness.dark;
    final androidSdkInt = RefenaScope.defaultRef.read(deviceInfoProvider).androidSdkInt ?? 0;
    final bool edgeToEdge = androidSdkInt >= 29;

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); // ignore: unawaited_futures

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: brightness == Brightness.light ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: edgeToEdge ? Colors.transparent : (darkMode ? Colors.black : Colors.white),
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: darkMode ? Brightness.light : Brightness.dark,
      ),
    );
  } else {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarBrightness: brightness, // iOS
        statusBarColor: Colors.transparent, // Not relevant to this issue
      ),
    );
  }
}

extension ThemeDataExt on ThemeData {
  /// This is the actual [cardColor] being used.
  Color get cardColorWithElevation {
    return ElevationOverlay.applySurfaceTint(cardColor, colorScheme.surfaceTint, 1);
  }
}

extension ColorSchemeExt on ColorScheme {
  Color get warning {
    return Colors.orange;
  }

  Color? get secondaryContainerIfDark {
    return brightness == Brightness.dark ? secondaryContainer : null;
  }

  Color? get onSecondaryContainerIfDark {
    return brightness == Brightness.dark ? onSecondaryContainer : null;
  }
}

extension InputDecorationThemeExt on InputDecorationThemeData {
  BorderRadius get borderRadius {
    final border = enabledBorder;
    if (border is OutlineInputBorder) {
      return border.borderRadius;
    }
    return _borderRadius;
  }
}

/// A remote has no pointer, so the subtle default focus highlight is the only hint of where the user is.
/// The ring is drawn outside the focused element, so one color contrasts with the page behind every element.
BorderSide tvFocusRing(ColorScheme colorScheme) {
  return BorderSide(color: colorScheme.onSurface, width: 2, strokeAlign: BorderSide.strokeAlignOutside);
}

ThemeData _withFocusRing(ThemeData theme) {
  final ring = tvFocusRing(theme.colorScheme);

  ButtonStyle withRing(ButtonStyle? style) {
    final side = style?.side;
    return (style ?? const ButtonStyle()).copyWith(
      side: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.focused) ? ring : side?.resolve(states)),
    );
  }

  return theme.copyWith(
    elevatedButtonTheme: ElevatedButtonThemeData(style: withRing(theme.elevatedButtonTheme.style)),
    filledButtonTheme: FilledButtonThemeData(style: withRing(theme.filledButtonTheme.style)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: withRing(theme.outlinedButtonTheme.style)),
    textButtonTheme: TextButtonThemeData(style: withRing(theme.textButtonTheme.style)),
    iconButtonTheme: IconButtonThemeData(style: withRing(theme.iconButtonTheme.style)),
  );
}

ColorScheme _determineColorScheme(ColorMode mode, Color customColor, Brightness brightness, DynamicColors? dynamicColors) {
  final defaultColorScheme = ColorScheme.fromSeed(
    seedColor: Colors.teal,
    brightness: brightness,
  );

  final colorScheme = switch (mode) {
    ColorMode.system => brightness == Brightness.light ? dynamicColors?.light : dynamicColors?.dark,
    ColorMode.localsend => null,
    ColorMode.liquidGlass => throw 'Should reach here',
    ColorMode.oled => (dynamicColors?.dark ?? defaultColorScheme).copyWith(
      surface: Colors.black,
    ),
    ColorMode.yaru => throw 'Should reach here',
    ColorMode.custom => ColorScheme.fromSeed(
      seedColor: customColor,
      brightness: brightness,
    ),
  };

  return colorScheme ?? defaultColorScheme;
}

ThemeData _getYaruTheme(Brightness brightness) {
  final baseTheme = brightness == Brightness.light ? yaru.yaruLight : yaru.yaruDark;
  final colorScheme = baseTheme.colorScheme;

  final lightInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: _borderRadius,
  );

  final darkInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: _borderRadius,
  );

  InputDecorationThemeData;

  return baseTheme.copyWith(
    // same density on all platforms so desktop matches mobile (defaults to compact on desktop)
    visualDensity: VisualDensity.standard,
    navigationBarTheme: colorScheme.brightness == Brightness.dark
        ? NavigationBarThemeData(
            iconTheme: WidgetStateProperty.all(const IconThemeData(color: Colors.white)),
          )
        : null,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.secondaryContainer,
      border: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      focusedBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      enabledBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: colorScheme.brightness == Brightness.dark ? Colors.white : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
  );
}
