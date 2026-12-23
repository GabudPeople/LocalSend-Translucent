import 'package:flutter/material.dart';
import 'package:localsend_app/config/liquid_glass.dart';
import 'package:routerino/routerino.dart';

class CustomBottomSheet extends StatelessWidget {
  final String title;
  final String? description;
  final Widget child;
  const CustomBottomSheet({
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final glass = context.liquidGlass;
    return RouterinoBottomSheet(
      title: title,
      description: description,
      backgroundColor: glass?.flyoutSolid ?? Theme.of(context).scaffoldBackgroundColor,
      borderRadius: glass?.cardRadius ?? 20,
      child: child,
    );
  }
}
