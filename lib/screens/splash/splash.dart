import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../main.dart';
import '../../data/app_state.dart';
import '../home_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _pulse;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;

  Timer? _navTimer;
  bool _timerDone = false;
  bool? _signedIn;

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _logoScale = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
    );
    _logoFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
    );
    _titleFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.35, 0.7, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _intro,
            curve: const Interval(0.35, 0.75, curve: Curves.easeOutCubic),
          ),
        );
    _taglineFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    );

    _intro.forward();
    _navTimer = Timer(const Duration(milliseconds: 3400), () {
      _timerDone = true;
      _goNext();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final signedIn = await AppScope.read(context).restoreSession();
      _signedIn = signedIn;
      _goNext();
    });
  }

  /// Leaves once the animation has played and the saved session is checked.
  /// [HomeGate] shows login when nobody is signed in.
  void _goNext() {
    if (!mounted || !_timerDone || _signedIn == null) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomeGate(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  // Expanding ring behind the logo; two rings offset by half a cycle.
  Widget _ring(double offset) {
    final t = (_pulse.value + offset) % 1.0;
    final size = 130 + t * 120;
    final alpha = ((1 - t) * 90).round();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withAlpha(alpha), width: 1.5),
      ),
    );
  }

  Widget _logo() {
    return Container(
      width: 130,
      height: 130,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: Colors.white.withAlpha(90), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(70),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
      ),
    );
  }

  Widget _loadingDots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final phase = _pulse.value * 4 * math.pi - i * 0.8;
        final scale = 0.6 + 0.4 * (0.5 + 0.5 * math.sin(phase));
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(
                  (120 + 135 * scale).round().clamp(0, 255),
                ),
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryLight,
                AppColors.primary,
                AppColors.primaryDark,
              ],
            ),
          ),
          child: Stack(
            children: [
              // Soft decorative blobs
              const Positioned(top: -80, right: -60, child: _Blob(size: 240)),
              const Positioned(
                bottom: -100,
                left: -80,
                child: _Blob(size: 300),
              ),
              const Positioned(top: 150, left: -40, child: _Blob(size: 90)),
              const Positioned(bottom: 180, right: -30, child: _Blob(size: 70)),

              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    SizedBox(
                      width: 260,
                      height: 260,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          FadeTransition(
                            opacity: _logoFade,
                            child: AnimatedBuilder(
                              animation: _pulse,
                              builder: (context, _) => Stack(
                                alignment: Alignment.center,
                                children: [_ring(0.0), _ring(0.5)],
                              ),
                            ),
                          ),
                          FadeTransition(
                            opacity: _logoFade,
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: _logo(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SlideTransition(
                      position: _titleSlide,
                      child: FadeTransition(
                        opacity: _titleFade,
                        child: Text(
                          kAppName.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FadeTransition(
                      opacity: _taglineFade,
                      child: Text(
                        'Trusted home help, right next door',
                        style: TextStyle(
                          color: Colors.white.withAlpha(215),
                          fontSize: 15,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _taglineFade,
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (context, _) => _loadingDots(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FadeTransition(
                      opacity: _taglineFade,
                      child: Text(
                        'CONNECTING MAIDS & EMPLOYERS',
                        style: TextStyle(
                          color: Colors.white.withAlpha(150),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withAlpha(14),
      ),
    );
  }
}
