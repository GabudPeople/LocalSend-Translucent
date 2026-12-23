import 'package:flutter/material.dart';
import 'package:localsend_app/config/liquid_glass.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/widget/tv_focus_ring.dart';

/// A [DropdownButton] with a custom theme.
/// Currently, there is no easy way to apply color and border radius to all [DropdownButton].
class CustomDropdownButton<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T>? onChanged;
  final bool expanded;

  const CustomDropdownButton({
    required this.value,
    required this.items,
    this.onChanged,
    this.expanded = true,
  });

  @override
  Widget build(BuildContext context) {
    final glass = context.liquidGlass;
    final borderRadius = Theme.of(context).inputDecorationTheme.borderRadius;
    final shape = RoundedRectangleBorder(
      borderRadius: borderRadius,
      side: glass != null ? BorderSide(color: glass.stroke, width: 1) : BorderSide.none,
    );
    final dropdown = DropdownButton<T>(
      value: value,
      isExpanded: expanded,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      underline: Container(),
      borderRadius: borderRadius,
      dropdownColor: glass?.flyoutSolid,
      items: items,
      onChanged: onChanged == null
          ? null
          : (value) {
              if (value != null) {
                onChanged!(value);
              }
            },
    );

    return TvFocusRing.around(
      shape: shape,
      child: Material(
        color: glass?.control ?? Theme.of(context).inputDecorationTheme.fillColor,
        shape: shape,
        clipBehavior: glass != null ? Clip.antiAlias : Clip.none,
        child: glass == null
            ? dropdown
            : GlassHighlightOverlay(
                rimInset: glass.rimInsetElement,
                showSheen: false,
                showTopRim: true,
                showBottomRim: true,
                child: dropdown,
              ),
      ),
    );
  }
}
