import 'package:flutter/material.dart';
import 'package:localsend_app/config/liquid_glass.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/widget/responsive_builder.dart';

class BigButton extends StatelessWidget {
  static const double desktopWidth = 100.0;
  static const double mobileWidth = 90.0;

  final IconData icon;
  final String label;
  final bool filled;
  final double? width;
  final VoidCallback onTap;

  const BigButton({
    required this.icon,
    required this.label,
    required this.filled,
    this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final glass = context.liquidGlass;
    final sizingInformation = SizingInformation(MediaQuery.sizeOf(context).width);
    final buttonWidth = width ?? (sizingInformation.isDesktop ? desktopWidth : mobileWidth);

    final borderRadius = glass?.elementBorderRadius ?? BorderRadius.circular(10);
    final button = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: glass != null
            ? (filled ? glass.accent : glass.control)
            : (filled ? colorScheme.primary : colorScheme.secondaryContainerIfDark),
        foregroundColor: glass != null
            ? (filled ? glass.onAccent : glass.ink)
            : (filled ? colorScheme.onPrimary : colorScheme.onSecondaryContainerIfDark),
        elevation: glass != null ? 0 : null,
        side: glass != null ? BorderSide(color: filled ? glass.accent.withValues(alpha: 0.4) : glass.stroke, width: 1) : null,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
        ),
        padding: const EdgeInsets.only(left: 2, right: 2, top: 10, bottom: 8),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon),
          FittedBox(
            alignment: Alignment.bottomCenter,
            child: Text(label, maxLines: 1),
          ),
        ],
      ),
    );

    return SizedBox(
      width: buttonWidth,
      height: 65.0,
      child: glass == null
          ? button
          : ClipRRect(
              borderRadius: borderRadius,
              child: GlassHighlightOverlay(
                rimInset: glass.rimInsetElement,
                showSheen: !filled,
                showTopRim: true,
                showBottomRim: !filled,
                topRimColor: filled ? Colors.white.withValues(alpha: 0.32) : glass.glassRimTop,
                child: button,
              ),
            ),
    );
  }
}
