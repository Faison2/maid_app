import 'package:flutter/material.dart';

import '../main.dart';

/// The welcome photo behind the splash and role screens, under a teal tint
/// so white text and the logo stay readable.
class PhotoBackground extends StatelessWidget {
  const PhotoBackground({
    super.key,
    required this.child,
    this.tint = PhotoTint.even,
  });

  final Widget child;
  final PhotoTint tint;

  static const String asset = 'assets/images/background.png';

  @override
  Widget build(BuildContext context) {
    final (stops, alphas) = switch (tint) {
      // Splash: tinted all over so the centred logo and title stand out.
      PhotoTint.even => (const [0.0, 0.5, 1.0], const [150, 175, 235]),
      // Role screen: darker band for the header, photo clear in the middle,
      // solid teal behind the cards.
      PhotoTint.bottom => (
        const [0.0, 0.3, 0.55, 1.0],
        const [130, 60, 215, 250],
      ),
      // Login: readable top bar and headline; the form panel covers the rest.
      PhotoTint.login => (
        const [0.0, 0.25, 0.5, 1.0],
        const [150, 70, 200, 250],
      ),
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        if (tint == PhotoTint.login)
          // Only the top of the screen shows the photo here, so fit it to
          // the screen width and keep the face in view above the headline.
          Align(
            alignment: Alignment.topCenter,
            child: Image.asset(
              asset,
              width: double.infinity,
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.medium,
            ),
          )
        else
          Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: const Alignment(-0.3, -0.6),
            filterQuality: FilterQuality.medium,
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: stops,
              colors: [
                for (var i = 0; i < alphas.length; i++)
                  (i < alphas.length - 1
                          ? AppColors.primary
                          : AppColors.primaryDark)
                      .withAlpha(alphas[i]),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

enum PhotoTint { even, bottom, login }
