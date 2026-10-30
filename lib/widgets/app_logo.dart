import 'package:flutter/material.dart';

/// The app logo (navy rounded square included in the image).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      semanticLabel: 'Neslužbeni FERIT raspored',
    );
  }
}
