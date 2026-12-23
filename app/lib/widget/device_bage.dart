import 'package:flutter/material.dart';
import 'package:localsend_app/config/liquid_glass.dart';

class DeviceBadge extends StatelessWidget {
  final Color backgroundColor;
  final Color foregroundColor;
  final String label;

  const DeviceBadge({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final glass = context.liquidGlass;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: glass != null ? 1 : 0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(glass != null ? 6 : 5),
        border: glass != null ? Border.all(color: glass.stroke, width: 1) : null,
      ),
      child: Text(label, style: TextStyle(color: foregroundColor)),
    );
  }
}
