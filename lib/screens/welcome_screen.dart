import 'package:flutter/material.dart';

import 'package:kriva_zgrada/screens/study_category_screen.dart';
import 'package:kriva_zgrada/theme/app_colors.dart';
import 'package:kriva_zgrada/widgets/app_logo.dart';

/// Početni zaslon – shown until the student has chosen a study.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // At least 46% of the screen (as in the design), more if the text
          // needs it on a small phone or with a large system font.
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.sizeOf(context).height * 0.46,
            ),
            child: const SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(28, 24, 28, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppLogo(size: 96),
                    SizedBox(height: 24),
                    Text(
                      'Kriva zgrada',
                      style: TextStyle(
                        fontSize: 34,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Trpimirova ili Kampus?',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Odaberi studij i grupe jednom i odmah vidi samo '
                      'svoje termine.',
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ClipPath(
              clipper: _ArcClipper(),
              child: Container(
                width: double.infinity,
                color: AppColors.navy,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 40, 28, 16),
                    child: Column(
                      children: [
                        const Expanded(
                          child: Center(
                            child: Icon(
                              Icons.school_outlined,
                              size: 72,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.navy,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) =>
                                    const StudyCategoryScreen(),
                              ),
                            ),
                            child: const Text('Započni'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Neslužbena aplikacija, nije povezana s FERIT-om.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.onNavyMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuts the top edge into one arc: highest in the middle, lower at the sides.
class _ArcClipper extends CustomClipper<Path> {
  static const _sideDrop = 26.0;

  @override
  Path getClip(Size size) {
    // A quadratic curve's middle point lies halfway between the control
    // point and the ends, so a control point at -26 puts the peak at 0.
    return Path()
      ..moveTo(0, _sideDrop)
      ..quadraticBezierTo(size.width / 2, -_sideDrop, size.width, _sideDrop)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_ArcClipper oldClipper) => false;
}
