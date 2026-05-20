import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../app_colors.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isLoading = false;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);
    final signedIn = await authService.signInWithGoogle();
    if (mounted) {
      setState(() => _isLoading = false);
      if (signedIn || authService.isAuthenticated) {
        context.go('/');
        return;
      }
      final error = authService.lastErrorMessage;
      if (error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }

  Future<void> _handleFacebookSignIn() async {
    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);
    final signedIn = await authService.signInWithFacebook();
    if (mounted) {
      setState(() => _isLoading = false);
      if (signedIn || authService.isAuthenticated) {
        context.go('/');
        return;
      }
      final error = authService.lastErrorMessage;
      if (error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF131313), // Deep dark premium background
      body: Stack(
        children: [
          // Premium Mesh background with Radial Gradient glow at center-top
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.4),
                  radius: 1.2,
                  colors: [
                    Color(0x18A3E635), // 10% Opacity Lime Green glow
                    Color(0x00000000), // Fades to solid black/dark
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 24),

                          // Branding Header
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: const Color(0x13A3E635),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0x2AA3E635),
                                width: 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x12A3E635),
                                  blurRadius: 20,
                                  spreadRadius: 4,
                                )
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(30),
                              child: Padding(
                                padding: const EdgeInsets.all(4.0), // beautiful, tight spacing to make the icon large and clear
                                child: Image.network(
                                  'screen.png',
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const _ZLogoSign(size: 28);
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          RichText(
                            text: TextSpan(
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1,
                              ),
                              children: const [
                                TextSpan(
                                  text: 'Z',
                                  style: TextStyle(color: AppColors.accent),
                                ),
                                TextSpan(
                                  text: 'aroorat',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: const Color(0xFFC3C9B4),
                                fontWeight: FontWeight.w500,
                              ),
                              children: const [
                                TextSpan(text: 'Har '),
                                TextSpan(
                                  text: 'Zaroorat',
                                  style: TextStyle(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextSpan(text: ' Ka, Ek '),
                                TextSpan(
                                  text: 'Trusted',
                                  style: TextStyle(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextSpan(text: ' Saathi'),
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // Hero Image Area with Animated Floating Badges
                          Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              // Backglow element
                              Container(
                                width: 440,
                                height: 440,
                                decoration: const BoxDecoration(
                                  color: Color(0x06A3E635),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x0FA3E635),
                                      blurRadius: 200,
                                      spreadRadius: 30,
                                    )
                                  ],
                                ),
                              ),

                              // Styled 3D Character Hero (No ClipRRect, letting full transparent png blend naturally)
                              Image.network(
                                'https://lh3.googleusercontent.com/aida-public/AB6AXuDoLC8tFST3pgBRF8NM-yo24nOpziGIv9QIcWCIySlVEJR6yRfjbjIpWHVsTsTVkWsmHwwLGnPyniUMRPd_kMVa6LzUCoDktxxzz2WF3rJ0YqGJKKpKCm_lgUBQ0d5KrekAUzYJolxY3qWxHtOIMaOenY4pPX2z5ugoH3zocXNuHiMPwx6yEpOSNYhYPqU4HE6DTZLLz4TtnGsVNa1auVJG6DzAnf0zFElZFtrV1KIwPky9JinM8ZTdYtjDzYjsuaExApv8Jg_yaXQC',
                                height: 520,
                                width: 520,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return const SizedBox(
                                    height: 520,
                                    width: 520,
                                    child: Icon(
                                      Icons.person,
                                      color: AppColors.accent,
                                      size: 180,
                                    ),
                                  );
                                },
                              ),

                              // Floating Badge: Services (Top Left)
                              const Positioned(
                                top: 40,
                                left: 25,
                                child: _FloatingGlassCard(
                                  icon: Icons.grid_view,
                                  label: 'Services',
                                  animationDelayMs: 600,
                                ),
                              ),

                              // Floating Badge: AI Assistant (Top Right)
                              const Positioned(
                                top: 40,
                                right: 25,
                                child: _FloatingGlassCard(
                                  icon: Icons.smart_toy,
                                  label: 'AI Assistant',
                                  animationDelayMs: 0,
                                ),
                              ),

                              // Floating Badge: Nearby (Bottom Left)
                              const Positioned(
                                bottom: 120,
                                left: 20,
                                child: _FloatingGlassCard(
                                  icon: Icons.location_on,
                                  label: 'Nearby',
                                  animationDelayMs: 1200,
                                ),
                              ),

                              // Floating Badge: Trusted (Bottom Right)
                              const Positioned(
                                bottom: 120,
                                right: 20,
                                child: _FloatingGlassCard(
                                  icon: Icons.verified_user,
                                  label: 'Trusted',
                                  animationDelayMs: 1800,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Service details headline
                          Text(
                            'AI-Powered Services',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'For Your Everyday Needs',
                            style: GoogleFonts.plusJakartaSans(
                              color: const Color(0xFFC3C9B4),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          const SizedBox(height: 32),

                            // Actions: Google & Facebook
                            _SocialButton(
                              icon: Icons.g_mobiledata,
                              label: 'Continue with Google',
                              color: Colors.white,
                              textColor: Colors.black87,
                              onPressed: _isLoading ? null : _handleGoogleSignIn,
                              isGoogle: true,
                            ),
                            const SizedBox(height: 16),
                            _SocialButton(
                              icon: Icons.facebook,
                              label: 'Continue with Facebook',
                              color: const Color(0xFF1877F2),
                              textColor: Colors.white,
                              onPressed: _isLoading ? null : _handleFacebookSignIn,
                            ),

                            const SizedBox(height: 40),

                            // Trust Badges Grid/Footer
                            Container(
                              padding: const EdgeInsets.only(top: 24, bottom: 20),
                              decoration: const BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: Colors.white10,
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: _TrustBadge(
                                      icon: Icons.verified,
                                      label: 'Verified\nProfessionals',
                                    ),
                                  ),
                                  Container(
                                    height: 32,
                                    width: 1,
                                    color: Colors.white10,
                                  ),
                                  const Expanded(
                                    child: _TrustBadge(
                                      icon: Icons.schedule,
                                      label: 'On-Time\nService',
                                    ),
                                  ),
                                  Container(
                                    height: 32,
                                    width: 1,
                                    color: Colors.white10,
                                  ),
                                  const Expanded(
                                    child: _TrustBadge(
                                      icon: Icons.support_agent,
                                      label: '24/7\nSupport',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.5),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback? onPressed;
  final bool isGoogle;

  const _SocialButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.textColor,
    this.onPressed,
    this.isGoogle = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          boxShadow: [
            BoxShadow(
              color: isGoogle
                  ? Colors.black.withValues(alpha: 0.15)
                  : const Color(0x221877F2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: textColor,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(27),
              side: isGoogle
                  ? const BorderSide(color: Color(0x10000000), width: 1)
                  : BorderSide.none,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isGoogle)
                // Premium large text-based Google icon looks cleaner
                Text(
                  'G',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                )
              else
                Icon(icon, size: 24),
              const SizedBox(width: 12),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingGlassCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final int animationDelayMs;

  const _FloatingGlassCard({
    required this.icon,
    required this.label,
    required this.animationDelayMs,
  });

  @override
  State<_FloatingGlassCard> createState() => _FloatingGlassCardState();
}

class _FloatingGlassCardState extends State<_FloatingGlassCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _animation = Tween<double>(begin: -5.0, end: 5.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    Future.delayed(Duration(milliseconds: widget.animationDelayMs), () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: child,
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                color: AppColors.accent,
                size: 15,
              ),
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TrustBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: AppColors.accent,
          size: 18,
        ),
        const SizedBox(height: 6),
        Text(
          label.toUpperCase(),
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 8,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFC3C9B4),
            height: 1.2,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }
}

class _ZLogoSign extends StatelessWidget {
  final double size;
  const _ZLogoSign({this.size = 32.0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ZPainter(),
      ),
    );
  }
}

class _ZPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFA3E635) // Lime Green
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.22 // Matches user's thick signature
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.24, size.height * 0.26)
      ..lineTo(size.width * 0.76, size.height * 0.26)
      ..lineTo(size.width * 0.24, size.height * 0.74)
      ..lineTo(size.width * 0.76, size.height * 0.74);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
