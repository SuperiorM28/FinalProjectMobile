import 'dart:ui';

import 'package:flutter/material.dart';

/// Layar pembuka (Splash Screen) "KosKu." dengan efek masuk **Blur In** halus
/// serta pendaran latar belakang sesuai properti Figma:
/// - Lingkaran kiri atas: 384x384, top -128, left -128, #5BB8FE (20%), Layer blur 128
/// - Lingkaran kanan bawah: 384x384, bottom -134, right -96, #0037B0 (40%), Layer blur 128
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _blurSigmaAnimation;
  late final Animation<double> _opacityAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();

    // Efek Blur In perlahan: dari buram (sigma 22) memfokus tajam ke 0
    _blurSigmaAnimation = Tween<double>(begin: 22.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.08, 1.0, curve: Curves.easeOutQuart),
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.70, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 1.10, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.08, 1.0, curve: Curves.easeOutQuart),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wordmark = Text.rich(
      TextSpan(
        style: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        ),
        children: [
          const TextSpan(
            text: 'Kos',
            style: TextStyle(color: Color(0xFF00297A)),
          ),
          const TextSpan(
            text: 'Ku',
            style: TextStyle(color: Color(0xFF0044CC)),
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Container(
              width: 7.5,
              height: 7.5,
              margin: const EdgeInsets.only(left: 1.5),
              decoration: const BoxDecoration(
                color: Color(0xFF0044CC),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            // Overlay+Blur Kiri Atas: 384x384, Top -128, Left -128, #5BB8FE 20%, Blur 128
            Positioned(
              top: -128,
              left: -128,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: 64,
                    sigmaY: 64,
                    tileMode: TileMode.decal,
                  ),
                  child: Container(
                    width: 384,
                    height: 384,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF5BB8FE).withValues(alpha: 0.20),
                    ),
                  ),
                ),
              ),
            ),

            // Overlay+Blur Kanan Bawah: 384x384, #0037B0 40%, Blur 128
            Positioned(
              bottom: -134,
              right: -96,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: 64,
                    sigmaY: 64,
                    tileMode: TileMode.decal,
                  ),
                  child: Container(
                    width: 384,
                    height: 384,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF0037B0).withValues(alpha: 0.40),
                    ),
                  ),
                ),
              ),
            ),

            // Wordmark "KosKu." masuk dengan animasi Blur In
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                child: wordmark,
                builder: (context, child) {
                  final sigma = _blurSigmaAnimation.value;
                  return Opacity(
                    opacity: _opacityAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: sigma > 0.05
                          ? ImageFiltered(
                              imageFilter: ImageFilter.blur(
                                sigmaX: sigma,
                                sigmaY: sigma,
                                tileMode: TileMode.decal,
                              ),
                              child: child,
                            )
                          : child,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
