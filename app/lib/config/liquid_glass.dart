import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:localsend_app/util/native/liquid_glass_platform.dart';

/// Design tokens for the Argus-inspired LiquidGlass theme.
///
/// Values mirror `GabudPeople/Argus` (`liquidglass-v0.9.2`, `resources/theme.json`).
@immutable
class LiquidGlassTokens extends ThemeExtension<LiquidGlassTokens> {
  final bool isDark;

  final Color accent;
  final Color onAccent;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color windowBg;

  final Color glassTint;
  final Color glassLayer;
  final Color glassChart;
  final Color layerStrong;

  final Color glassSheenTop;
  final Color glassSheenBottom;
  final Color glassRimTop;
  final Color glassRimBottom;

  final Color hover;
  final Color hoverStrong;
  final Color press;
  final Color stroke;
  final Color strokeStrong;

  final Color control;
  final Color controlHover;
  final Color controlChecked;

  final Color flyout;
  final Color tip;
  final Color monitorFloor;
  final Color scrim;
  final Color danger;
  final Color onDanger;
  final Color scrollThumb;
  final Color scrollThumbHover;

  final double cardRadius;
  final double elementRadius;
  final double rimInsetCard;
  final double rimInsetElement;
  final double blurSigma;

  const LiquidGlassTokens({
    required this.isDark,
    required this.accent,
    required this.onAccent,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.windowBg,
    required this.glassTint,
    required this.glassLayer,
    required this.glassChart,
    required this.layerStrong,
    required this.glassSheenTop,
    required this.glassSheenBottom,
    required this.glassRimTop,
    required this.glassRimBottom,
    required this.hover,
    required this.hoverStrong,
    required this.press,
    required this.stroke,
    required this.strokeStrong,
    required this.control,
    required this.controlHover,
    required this.controlChecked,
    required this.flyout,
    required this.tip,
    required this.monitorFloor,
    required this.scrim,
    required this.danger,
    required this.onDanger,
    required this.scrollThumb,
    required this.scrollThumbHover,
    this.cardRadius = 12.0,
    this.elementRadius = 8.0,
    this.rimInsetCard = 10.0,
    this.rimInsetElement = 6.0,
    this.blurSigma = 18.0,
  });

  /// Clear neutral obsidian glass (Argus `dark` palette).
  factory LiquidGlassTokens.dark({double blurSigma = 18.0}) => LiquidGlassTokens(
    isDark: true,
    accent: const Color(0xFF4CC2FF),
    onAccent: const Color(0xFF00213B),
    ink: const Color(0xFFF1F2F6),
    ink2: const Color(0xFFB4B8C6),
    ink3: const Color(0xFF7B7F90),
    windowBg: const Color(0xFF101012),
    glassTint: const Color(0x3D060608), // rgb(6 6 8 / 0.24)
    glassLayer: const Color(0x3D0C0D10), // rgb(12 13 16 / 0.24)
    glassChart: const Color(0x3808090C), // rgb(8 9 12 / 0.22)
    layerStrong: const Color(0x701A1B20), // rgb(26 27 32 / 0.44)
    glassSheenTop: const Color(0x06FFFFFF), // rgb(255 255 255 / 0.025)
    glassSheenBottom: const Color(0x0A000000), // rgb(0 0 0 / 0.04)
    glassRimTop: const Color(0x1AFFFFFF), // rgb(255 255 255 / 0.10)
    glassRimBottom: const Color(0x0FFFFFFF), // rgb(255 255 255 / 0.06)
    hover: const Color(0x0DFFFFFF), // rgb(255 255 255 / 0.05)
    hoverStrong: const Color(0x17FFFFFF), // rgb(255 255 255 / 0.09)
    press: const Color(0x08FFFFFF), // rgb(255 255 255 / 0.03)
    stroke: const Color(0x13FFFFFF), // rgb(255 255 255 / 0.075)
    strokeStrong: const Color(0x24FFFFFF), // rgb(255 255 255 / 0.14)
    control: const Color(0x0BFFFFFF), // rgb(255 255 255 / 0.045)
    controlHover: const Color(0x16FFFFFF), // rgb(255 255 255 / 0.085)
    controlChecked: const Color(0x21FFFFFF), // rgb(255 255 255 / 0.13)
    flyout: const Color(0xE6121316), // rgb(18 19 22 / 0.90)
    tip: const Color(0xF0141519), // rgb(20 21 25 / 0.94)
    monitorFloor: const Color(0xFF141518),
    scrim: const Color(0x75000000), // rgb(0 0 0 / 0.46)
    danger: const Color(0xFFFF6A5C),
    onDanger: const Color(0xFF2A0400),
    scrollThumb: const Color(0x38FFFFFF), // rgb(255 255 255 / 0.22)
    scrollThumbHover: const Color(0x5CFFFFFF), // rgb(255 255 255 / 0.36)
    blurSigma: blurSigma,
  );

  /// Clear frosted daylight glass (Argus `light` palette).
  factory LiquidGlassTokens.light({double blurSigma = 18.0}) => LiquidGlassTokens(
    isDark: false,
    accent: const Color(0xFF0067C0),
    onAccent: const Color(0xFFFFFFFF),
    ink: const Color(0xFF1B1C22),
    ink2: const Color(0xFF5B5F6D),
    ink3: const Color(0xFF8E92A0),
    windowBg: const Color(0xFFF3F3F3),
    glassTint: const Color(0x29F0F2F8), // rgb(240 242 248 / 0.16)
    glassLayer: const Color(0x47FFFFFF), // rgb(255 255 255 / 0.28)
    glassChart: const Color(0x57FFFFFF), // rgb(255 255 255 / 0.34)
    layerStrong: const Color(0x80FFFFFF), // rgb(255 255 255 / 0.50)
    glassSheenTop: const Color(0x38FFFFFF), // rgb(255 255 255 / 0.22)
    glassSheenBottom: const Color(0x0AFFFFFF), // rgb(255 255 255 / 0.04)
    glassRimTop: const Color(0x99FFFFFF), // rgb(255 255 255 / 0.60)
    glassRimBottom: const Color(0x1A000000), // rgb(0 0 0 / 0.10)
    hover: const Color(0x0A000000), // rgb(0 0 0 / 0.04)
    hoverStrong: const Color(0x12000000), // rgb(0 0 0 / 0.07)
    press: const Color(0x13000000), // rgb(0 0 0 / 0.075)
    stroke: const Color(0x17000000), // rgb(0 0 0 / 0.09)
    strokeStrong: const Color(0x29000000), // rgb(0 0 0 / 0.16)
    control: const Color(0x70FFFFFF), // rgb(255 255 255 / 0.44)
    controlHover: const Color(0x9EFFFFFF), // rgb(255 255 255 / 0.62)
    controlChecked: const Color(0xC7FFFFFF), // rgb(255 255 255 / 0.78)
    flyout: const Color(0xE6F8F9FC), // rgb(248 249 252 / 0.90)
    tip: const Color(0xF0FCFCFE), // rgb(252 252 254 / 0.94)
    monitorFloor: const Color(0xFFECECEF),
    scrim: const Color(0x42000000), // rgb(0 0 0 / 0.26)
    danger: const Color(0xFFC42B1C),
    onDanger: const Color(0xFFFFFFFF),
    scrollThumb: const Color(0x38000000), // rgb(0 0 0 / 0.22)
    scrollThumbHover: const Color(0x61000000), // rgb(0 0 0 / 0.38)
    blurSigma: blurSigma,
  );

  BorderRadius get cardBorderRadius => BorderRadius.circular(cardRadius);
  BorderRadius get elementBorderRadius => BorderRadius.circular(elementRadius);

  /// Opaque flyout surface matching Argus `widgets::solid(p.flyout)` so
  /// dialogs, menus, sheets, and snackbars stay crisp over live backdrops.
  Color get flyoutSolid => flyout.withValues(alpha: 1.0);

  @override
  LiquidGlassTokens copyWith({
    bool? isDark,
    Color? accent,
    Color? onAccent,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? windowBg,
    Color? glassTint,
    Color? glassLayer,
    Color? glassChart,
    Color? layerStrong,
    Color? glassSheenTop,
    Color? glassSheenBottom,
    Color? glassRimTop,
    Color? glassRimBottom,
    Color? hover,
    Color? hoverStrong,
    Color? press,
    Color? stroke,
    Color? strokeStrong,
    Color? control,
    Color? controlHover,
    Color? controlChecked,
    Color? flyout,
    Color? tip,
    Color? monitorFloor,
    Color? scrim,
    Color? danger,
    Color? onDanger,
    Color? scrollThumb,
    Color? scrollThumbHover,
    double? cardRadius,
    double? elementRadius,
    double? rimInsetCard,
    double? rimInsetElement,
    double? blurSigma,
  }) {
    return LiquidGlassTokens(
      isDark: isDark ?? this.isDark,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      windowBg: windowBg ?? this.windowBg,
      glassTint: glassTint ?? this.glassTint,
      glassLayer: glassLayer ?? this.glassLayer,
      glassChart: glassChart ?? this.glassChart,
      layerStrong: layerStrong ?? this.layerStrong,
      glassSheenTop: glassSheenTop ?? this.glassSheenTop,
      glassSheenBottom: glassSheenBottom ?? this.glassSheenBottom,
      glassRimTop: glassRimTop ?? this.glassRimTop,
      glassRimBottom: glassRimBottom ?? this.glassRimBottom,
      hover: hover ?? this.hover,
      hoverStrong: hoverStrong ?? this.hoverStrong,
      press: press ?? this.press,
      stroke: stroke ?? this.stroke,
      strokeStrong: strokeStrong ?? this.strokeStrong,
      control: control ?? this.control,
      controlHover: controlHover ?? this.controlHover,
      controlChecked: controlChecked ?? this.controlChecked,
      flyout: flyout ?? this.flyout,
      tip: tip ?? this.tip,
      monitorFloor: monitorFloor ?? this.monitorFloor,
      scrim: scrim ?? this.scrim,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      scrollThumb: scrollThumb ?? this.scrollThumb,
      scrollThumbHover: scrollThumbHover ?? this.scrollThumbHover,
      cardRadius: cardRadius ?? this.cardRadius,
      elementRadius: elementRadius ?? this.elementRadius,
      rimInsetCard: rimInsetCard ?? this.rimInsetCard,
      rimInsetElement: rimInsetElement ?? this.rimInsetElement,
      blurSigma: blurSigma ?? this.blurSigma,
    );
  }

  @override
  LiquidGlassTokens lerp(ThemeExtension<LiquidGlassTokens>? other, double t) {
    if (other is! LiquidGlassTokens) {
      return this;
    }
    return LiquidGlassTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      ink2: Color.lerp(ink2, other.ink2, t)!,
      ink3: Color.lerp(ink3, other.ink3, t)!,
      windowBg: Color.lerp(windowBg, other.windowBg, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      glassLayer: Color.lerp(glassLayer, other.glassLayer, t)!,
      glassChart: Color.lerp(glassChart, other.glassChart, t)!,
      layerStrong: Color.lerp(layerStrong, other.layerStrong, t)!,
      glassSheenTop: Color.lerp(glassSheenTop, other.glassSheenTop, t)!,
      glassSheenBottom: Color.lerp(glassSheenBottom, other.glassSheenBottom, t)!,
      glassRimTop: Color.lerp(glassRimTop, other.glassRimTop, t)!,
      glassRimBottom: Color.lerp(glassRimBottom, other.glassRimBottom, t)!,
      hover: Color.lerp(hover, other.hover, t)!,
      hoverStrong: Color.lerp(hoverStrong, other.hoverStrong, t)!,
      press: Color.lerp(press, other.press, t)!,
      stroke: Color.lerp(stroke, other.stroke, t)!,
      strokeStrong: Color.lerp(strokeStrong, other.strokeStrong, t)!,
      control: Color.lerp(control, other.control, t)!,
      controlHover: Color.lerp(controlHover, other.controlHover, t)!,
      controlChecked: Color.lerp(controlChecked, other.controlChecked, t)!,
      flyout: Color.lerp(flyout, other.flyout, t)!,
      tip: Color.lerp(tip, other.tip, t)!,
      monitorFloor: Color.lerp(monitorFloor, other.monitorFloor, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      scrollThumb: Color.lerp(scrollThumb, other.scrollThumb, t)!,
      scrollThumbHover: Color.lerp(scrollThumbHover, other.scrollThumbHover, t)!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t)!,
      elementRadius: lerpDouble(elementRadius, other.elementRadius, t)!,
      rimInsetCard: lerpDouble(rimInsetCard, other.rimInsetCard, t)!,
      rimInsetElement: lerpDouble(rimInsetElement, other.rimInsetElement, t)!,
      blurSigma: lerpDouble(blurSigma, other.blurSigma, t)!,
    );
  }
}

extension LiquidGlassContextExt on BuildContext {
  /// Returns the active [LiquidGlassTokens], or `null` when a classic theme is active.
  LiquidGlassTokens? get liquidGlass => Theme.of(this).extension<LiquidGlassTokens>();
}

class _LiquidGlassBackdropScope extends InheritedWidget {
  final bool nativeBackdropActive;
  final bool nativeBlurAdjustable;

  const _LiquidGlassBackdropScope({
    required this.nativeBackdropActive,
    required this.nativeBlurAdjustable,
    required super.child,
  });

  @override
  bool updateShouldNotify(covariant _LiquidGlassBackdropScope oldWidget) =>
      oldWidget.nativeBackdropActive != nativeBackdropActive || oldWidget.nativeBlurAdjustable != nativeBlurAdjustable;
}

/// Hosts the LiquidGlass backdrop layer behind the entire app navigator and
/// notifies native desktop window integration when the theme or blur changes.
class LiquidGlassBackdropHost extends StatefulWidget {
  final Widget child;

  const LiquidGlassBackdropHost({
    required this.child,
    super.key,
  });

  /// Whether a native OS backdrop is visibly composited behind Flutter.
  static bool isNativeActiveOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_LiquidGlassBackdropScope>();
    return scope?.nativeBackdropActive ?? LiquidGlassPlatform.nativeBackdropActive;
  }

  /// Whether the active backdrop supports live blur slider updates.
  static bool isBlurAdjustableOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_LiquidGlassBackdropScope>();
    return scope?.nativeBlurAdjustable ?? LiquidGlassPlatform.nativeBlurAdjustable;
  }

  @override
  State<LiquidGlassBackdropHost> createState() => _LiquidGlassBackdropHostState();
}

class _LiquidGlassBackdropHostState extends State<LiquidGlassBackdropHost> {
  bool? _lastEnabled;
  bool? _lastDark;
  double? _lastBlur;
  int _syncSeq = 0;
  bool _nativeBackdropActive = false;
  bool _nativeBlurAdjustable = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = context.liquidGlass;
    final enabled = tokens != null;
    final dark = tokens?.isDark ?? (Theme.of(context).brightness == Brightness.dark);
    final blur = tokens?.blurSigma ?? 18.0;

    if (enabled != _lastEnabled || dark != _lastDark) {
      _lastEnabled = enabled;
      _lastDark = dark;
      _lastBlur = blur;
      unawaited(_syncPlatformBackdrop(enabled: enabled, dark: dark, blur: blur));
    } else if (enabled && blur != _lastBlur) {
      _lastBlur = blur;
      unawaited(_syncPlatformBlur(blur));
    }
  }

  Future<void> _syncPlatformBackdrop({
    required bool enabled,
    required bool dark,
    required double blur,
  }) async {
    final seq = ++_syncSeq;
    final active = await LiquidGlassPlatform.apply(enabled: enabled, dark: dark, blur: blur);
    final adjustable = LiquidGlassPlatform.nativeBlurAdjustable;
    if (mounted && seq == _syncSeq && (active != _nativeBackdropActive || adjustable != _nativeBlurAdjustable)) {
      setState(() {
        _nativeBackdropActive = active;
        _nativeBlurAdjustable = adjustable;
      });
    }
  }

  Future<void> _syncPlatformBlur(double blur) async {
    final seq = _syncSeq;
    final adjustable = await LiquidGlassPlatform.setBlur(blur);
    if (mounted && seq == _syncSeq && adjustable != _nativeBlurAdjustable) {
      setState(() {
        _nativeBlurAdjustable = adjustable;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.liquidGlass;
    final content = tokens == null
        ? widget.child
        : Stack(
            fit: StackFit.expand,
            children: [
              if (!_nativeBackdropActive)
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _LiquidGlassCanvasPainter(isDark: tokens.isDark),
                  ),
                ),
              IgnorePointer(
                child: ColoredBox(color: tokens.glassTint),
              ),
              widget.child,
            ],
          );

    return _LiquidGlassBackdropScope(
      nativeBackdropActive: _nativeBackdropActive,
      nativeBlurAdjustable: _nativeBlurAdjustable,
      child: content,
    );
  }
}

/// Subtle neutral obsidian / frosted daylight atmospheric canvas rendered when
/// native OS host backdrop translucency is unavailable (Linux, mobile, web, tests,
/// or opaque Windows fallback).
class _LiquidGlassCanvasPainter extends CustomPainter {
  final bool isDark;

  const _LiquidGlassCanvasPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    if (isDark) {
      canvas.drawRect(rect, Paint()..color = const Color(0xFF0D0E11));

      _drawGlow(
        canvas,
        size,
        center: const Alignment(-0.78, -0.72),
        radius: 0.95,
        color: const Color(0x52183049),
      );
      _drawGlow(
        canvas,
        size,
        center: const Alignment(0.82, -0.35),
        radius: 0.85,
        color: const Color(0x401E2331),
      );
      _drawGlow(
        canvas,
        size,
        center: const Alignment(0.15, 0.85),
        radius: 1.05,
        color: const Color(0x44132838),
      );
      _drawGlow(
        canvas,
        size,
        center: const Alignment(-0.20, 0.05),
        radius: 0.65,
        color: const Color(0x222C3442),
      );
    } else {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFECEFF4));

      _drawGlow(
        canvas,
        size,
        center: const Alignment(-0.72, -0.75),
        radius: 0.95,
        color: const Color(0x99C7E0FC),
      );
      _drawGlow(
        canvas,
        size,
        center: const Alignment(0.80, -0.30),
        radius: 0.90,
        color: const Color(0x88DFE6F2),
      );
      _drawGlow(
        canvas,
        size,
        center: const Alignment(0.20, 0.85),
        radius: 1.0,
        color: const Color(0x88D0E4F7),
      );
      _drawGlow(
        canvas,
        size,
        center: const Alignment(-0.10, 0.10),
        radius: 0.70,
        color: const Color(0xBBFFFFFF),
      );
    }
  }

  void _drawGlow(
    Canvas canvas,
    Size size, {
    required Alignment center,
    required double radius,
    required Color color,
  }) {
    final origin = center.alongSize(size);
    final extent = size.longestSide * radius;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: origin, radius: extent));
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassCanvasPainter oldDelegate) => oldDelegate.isDark != isDark;
}

/// Paints Argus's specular sheen and 1 px top/bottom bevel highlights over a
/// clipped glass container without interfering with gestures or hit-testing.
class GlassHighlightOverlay extends StatelessWidget {
  final Widget child;
  final double? rimInset;
  final bool showSheen;
  final bool showTopRim;
  final bool showBottomRim;
  final Color? topRimColor;
  final Color? bottomRimColor;

  const GlassHighlightOverlay({
    required this.child,
    this.rimInset,
    this.showSheen = true,
    this.showTopRim = true,
    this.showBottomRim = false,
    this.topRimColor,
    this.bottomRimColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.liquidGlass;
    if (tokens == null) {
      return child;
    }

    final inset = rimInset ?? tokens.rimInsetCard;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        if (showSheen)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      tokens.glassSheenTop,
                      tokens.glassSheenBottom,
                    ],
                  ),
                ),
              ),
            ),
          ),
        child,
        if (showTopRim)
          Positioned(
            left: inset,
            right: inset,
            top: 0,
            height: 1,
            child: IgnorePointer(
              child: ColoredBox(color: topRimColor ?? tokens.glassRimTop),
            ),
          ),
        if (showBottomRim)
          Positioned(
            left: inset,
            right: inset,
            bottom: 0,
            height: 1,
            child: IgnorePointer(
              child: ColoredBox(color: bottomRimColor ?? tokens.glassRimBottom),
            ),
          ),
      ],
    );
  }
}

/// Translucent LiquidGlass container mirroring Argus's `glass_layer` / `glass_chart`
/// cards with rounded corners, backdrop blur, hairline stroke, sheen, and 1 px rim.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final Color? color;
  final Color? borderColor;
  final Border? border;
  final BorderRadius? borderRadius;
  final double? blurSigma;
  final bool showSheen;
  final bool showTopRim;
  final bool showBottomRim;
  final double? rimInset;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;

  const GlassSurface({
    required this.child,
    this.color,
    this.borderColor,
    this.border,
    this.borderRadius,
    this.blurSigma,
    this.showSheen = true,
    this.showTopRim = true,
    this.showBottomRim = false,
    this.rimInset,
    this.margin,
    this.padding,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.liquidGlass;
    if (tokens == null) {
      return Padding(
        padding: margin ?? EdgeInsets.zero,
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
      );
    }

    final effectiveRadius = borderRadius ?? tokens.cardBorderRadius;
    final sigma = blurSigma ?? (LiquidGlassBackdropHost.isNativeActiveOf(context) ? 0.0 : tokens.blurSigma);
    final effectiveColor = color ?? tokens.glassLayer;
    final effectiveBorder = border ?? Border.all(color: borderColor ?? tokens.stroke, width: 1);

    Widget inner = DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: effectiveRadius,
        border: effectiveBorder,
      ),
      child: GlassHighlightOverlay(
        rimInset: rimInset ?? tokens.rimInsetCard,
        showSheen: showSheen,
        showTopRim: showTopRim,
        showBottomRim: showBottomRim,
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );

    if (sigma > 0) {
      inner = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: inner,
      );
    }

    final clipped = ClipRRect(
      borderRadius: effectiveRadius,
      child: inner,
    );

    if (margin != null && margin != EdgeInsets.zero) {
      return Padding(padding: margin!, child: clipped);
    }
    return clipped;
  }
}

/// Drop-in replacement for [Card] that renders Argus-style LiquidGlass when
/// [ColorMode.liquidGlass] is active, and falls back to a standard [Card]
/// for every classic theme.
class GlassCard extends StatelessWidget {
  final EdgeInsetsGeometry? margin;
  final ShapeBorder? shape;
  final Color? color;
  final Clip? clipBehavior;
  final bool blur;
  final bool strong;
  final Widget child;

  const GlassCard({
    this.margin,
    this.shape,
    this.color,
    this.clipBehavior,
    this.blur = true,
    this.strong = false,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.liquidGlass;
    if (tokens == null) {
      return Card(
        margin: margin,
        shape: shape,
        color: color,
        clipBehavior: clipBehavior,
        child: child,
      );
    }

    final bool isStadium = shape is StadiumBorder;
    final BorderRadius effectiveRadius = switch (shape) {
      RoundedRectangleBorder(:final borderRadius) => borderRadius.resolve(Directionality.of(context)),
      StadiumBorder() => BorderRadius.circular(999),
      _ => tokens.cardBorderRadius,
    };

    final double rimInset = isStadium ? 14 : tokens.rimInsetCard;
    final effectiveColor = color ?? (strong ? tokens.layerStrong : tokens.glassLayer);
    final effectiveMargin = margin ?? const EdgeInsets.all(4);

    return Padding(
      padding: effectiveMargin,
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: _maybeBlur(
          enabled: blur && !LiquidGlassBackdropHost.isNativeActiveOf(context),
          sigma: tokens.blurSigma,
          child: Material(
            color: effectiveColor,
            shape: isStadium
                ? StadiumBorder(side: BorderSide(color: tokens.stroke, width: 1))
                : RoundedRectangleBorder(
                    borderRadius: effectiveRadius,
                    side: BorderSide(color: tokens.stroke, width: 1),
                  ),
            clipBehavior: Clip.antiAlias,
            child: GlassHighlightOverlay(
              rimInset: rimInset,
              showSheen: true,
              showTopRim: true,
              showBottomRim: false,
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _maybeBlur({required bool enabled, required double sigma, required Widget child}) {
    if (!enabled || sigma <= 0) {
      return child;
    }
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: child,
    );
  }
}
