import 'package:flutter/material.dart';

/// The app logo: the app icon with rounded corners.
///
/// The image is a full square (rendered with square corners), and the
/// corners are rounded here. A PNG with "transparent" corners came out with
/// white ones, which showed on the navy header.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});

  final double size;

  /// The icon SVG's corner radius: rx 112 of a 512 px square.
  static const _cornerRatio = 112 / 512;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * _cornerRatio),
      child: Image.asset(
        'assets/images/logo.png',
        width: size,
        height: size,
        semanticLabel: 'Kriva zgrada',
      ),
    );
  }
}
