import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/splash_provider.dart';
import '../../providers/auth_provider.dart';
import 'package:google_fonts/google_fonts.dart';


class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with TickerProviderStateMixin {
  // Animation controllers
  late AnimationController _particleController;
  late AnimationController _logoController;
  late AnimationController _contentEntranceController;
  late AnimationController _lightSweepController;
  late AnimationController _exitController;

  // Animations
  late Animation<double> _logoFloatAnimation;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoGlowAnimation;
  late Animation<double> _textFadeAnimation;
  late Animation<double> _textSlideAnimation;
  late Animation<double> _sweepProgressAnimation;
  late Animation<double> _exitFadeAnimation;

  final List<Particle> _particles = [];
  final int _particleCount = 45;
  final Random _random = Random();

  bool _minDurationElapsed = false;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();

    // 1. Particle floating background controller
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // 2. Logo float & pulse controller
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _logoFloatAnimation = Tween<double>(begin: 0.0, end: -15.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeInOut,
      ),
    );

    _logoScaleAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeInOut,
      ),
    );

    _logoGlowAnimation = Tween<double>(begin: 0.4, end: 0.8).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeInOut,
      ),
    );

    // 3. Entrance animation for content (Text, details)
    _contentEntranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _textFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _contentEntranceController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _textSlideAnimation = Tween<double>(begin: 15.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _contentEntranceController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    // 4. Premium light sweep controller
    _lightSweepController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _sweepProgressAnimation = Tween<double>(begin: -0.8, end: 1.8).animate(
      CurvedAnimation(
        parent: _lightSweepController,
        curve: const Interval(0.1, 0.6, curve: Curves.easeInOutCubic),
      ),
    );

    // 5. Exit fade-out controller - extended to 400ms for premium fluid transition
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _exitFadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _exitController,
        curve: Curves.easeInOut,
      ),
    );

    // Initialize animation sequence
    _contentEntranceController.forward();

    // Trigger exit check after 3.5 seconds (total display time around 3.9s with transition)
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        _minDurationElapsed = true;
        _attemptExit();
      }
    });
  }

  void _attemptExit() {
    if (!_minDurationElapsed || _isExiting) return;

    final authNotifier = ref.read(authNotifierProvider);
    if (authNotifier.isAuthChecked) {
      _isExiting = true;
      // Allow an extra 200ms to let GoRouter perform the redirect and paint the first frame
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          _exitController.forward().then((_) {
            ref.read(splashProvider.notifier).completeSplash();
          });
        }
      });
    } else {
      // If auth is not checked yet, check again in 100 milliseconds
      Future.delayed(const Duration(milliseconds: 100), _attemptExit);
    }
  }

  void _initializeParticles(Size size) {
    if (_particles.isNotEmpty) return;
    for (int i = 0; i < _particleCount; i++) {
      _particles.add(Particle(
        x: _random.nextDouble() * size.width,
        y: _random.nextDouble() * size.height,
        size: _random.nextDouble() * 2.0 + 0.5,
        speedX: _random.nextDouble() * 0.3 - 0.15,
        speedY: _random.nextDouble() * 0.3 - 0.15,
        opacity: _random.nextDouble() * 0.5 + 0.1,
        glow: _random.nextDouble() * 12.0 + 6.0,
      ));
    }
  }

  void _updateParticles(Size size) {
    for (var p in _particles) {
      p.x += p.speedX;
      p.y += p.speedY;

      // Wrap-around screen bounds
      if (p.x < 0) p.x = size.width;
      if (p.x > size.width) p.x = 0;
      if (p.y < 0) p.y = size.height;
      if (p.y > size.height) p.y = 0;
    }
  }

  @override
  void dispose() {
    _particleController.dispose();
    _logoController.dispose();
    _contentEntranceController.dispose();
    _lightSweepController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaSize = MediaQuery.sizeOf(context);
    _initializeParticles(mediaSize);

    return FadeTransition(
      opacity: _exitFadeAnimation,
      child: Scaffold(
        backgroundColor: const Color(0xFF030504), // Dark AMOLED background
        body: Stack(
          children: [
            // 1. Ambient central radial glow
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.85,
                    colors: [
                      Color(0x2B10B981), // rgba(16, 185, 129, 0.17)
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // 2. Glowing particles canvas (RepaintBoundary for 60fps optimization)
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _particleController,
                  builder: (context, _) {
                    _updateParticles(mediaSize);
                    return CustomPaint(
                      painter: ParticlesPainter(particles: _particles),
                    );
                  },
                ),
              ),
            ),

            // 3. Premium Diagonal Light Sweep
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _sweepProgressAnimation,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: LightSweepPainter(progress: _sweepProgressAnimation.value),
                    );
                  },
                ),
              ),
            ),

            // 4. Central content
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo container with floating and pulsing scale
                  AnimatedBuilder(
                    animation: _logoController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _logoFloatAnimation.value),
                        child: Transform.scale(
                          scale: _logoScaleAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Animated outer glow behind logo
                        AnimatedBuilder(
                          animation: _logoController,
                          builder: (context, _) {
                            return Container(
                              width: 190,
                              height: 190,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    const Color(0xFF10B981).withValues(alpha: _logoGlowAnimation.value * 0.45),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.8],
                                ),
                              ),
                            );
                          },
                        ),
                        // The Logo
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF10B981).withValues(alpha: 0.35),
                                blurRadius: 40,
                                spreadRadius: 5,
                              )
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'web/screen.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                // High fidelity custom vector neon Z logo if asset is missing
                                return CustomPaint(
                                  size: const Size(120, 120),
                                  painter: StylizedZLogoPainter(),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 35),

                  // Brand name with wide spacing, fade-in and slide-up transition
                  AnimatedBuilder(
                    animation: _contentEntranceController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _textSlideAnimation.value),
                        child: Opacity(
                          opacity: _textFadeAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      'ZAROORAT',
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 12.0,
                        color: Colors.white,
                        shadows: [
                          const Shadow(
                            color: Color(0xFF10B981),
                            blurRadius: 15.0,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Particle configuration
class Particle {
  double x;
  double y;
  double size;
  double speedX;
  double speedY;
  double opacity;
  double glow;

  Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speedX,
    required this.speedY,
    required this.opacity,
    required this.glow,
  });
}

/// Painter for glowing particles
class ParticlesPainter extends CustomPainter {
  final List<Particle> particles;
  ParticlesPainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      final paint = Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: p.opacity)
        ..style = PaintingStyle.fill;

      // Draw standard shadow blur for the glow effect
      final glowPaint = Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: p.opacity * 0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.glow);

      canvas.drawCircle(Offset(p.x, p.y), p.size + 2, glowPaint);
      canvas.drawCircle(Offset(p.x, p.y), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ParticlesPainter oldDelegate) => true;
}

/// Painter for premium diagonal light sweep
class LightSweepPainter extends CustomPainter {
  final double progress;
  LightSweepPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress < -0.6 || progress > 1.6) return;

    final paint = Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-1.5, -1.0),
        end: const Alignment(1.5, 1.0),
        colors: [
          Colors.transparent,
          const Color(0x0510B981), // rgba(16, 185, 129, 0.02)
          const Color(0x2810B981), // rgba(16, 185, 129, 0.15)
          Colors.white.withValues(alpha: 0.24), // white sweep line
          const Color(0x2810B981),
          const Color(0x0510B981),
          Colors.transparent,
        ],
        stops: [
          (progress - 0.4).clamp(0.0, 1.0),
          (progress - 0.25).clamp(0.0, 1.0),
          (progress - 0.1).clamp(0.0, 1.0),
          progress.clamp(0.0, 1.0),
          (progress + 0.1).clamp(0.0, 1.0),
          (progress + 0.25).clamp(0.0, 1.0),
          (progress + 0.4).clamp(0.0, 1.0),
        ],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant LightSweepPainter oldDelegate) => oldDelegate.progress != progress;
}

/// Beautiful stylized glowing vector 'Z' logo matching user screenshot
class StylizedZLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Glowing shadow
    final glowPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);

    // Neon solid line
    final solidPaint = Paint()
      ..color = const Color(0xFF10B981)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    // Beautiful stylized Z coordinates centered
    path.moveTo(w * 0.32, h * 0.35);
    path.lineTo(w * 0.68, h * 0.35);
    path.lineTo(w * 0.32, h * 0.65);
    path.lineTo(w * 0.68, h * 0.65);

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, solidPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
