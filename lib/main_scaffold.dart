import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainScaffold extends StatefulWidget {
  final Widget child;
  
  const MainScaffold({super.key, required this.child});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  Offset? _fabPosition;
  bool _isInitialized = false;

  @override
  Widget build(BuildContext context) {
    final String location = GoRouterState.of(context).uri.toString();
    final bool showFab = location != '/ai-chat';

    return Scaffold(
      extendBody: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (!_isInitialized) {
            // Initial position: Bottom right above the custom bottom bar
            _fabPosition = Offset(
              constraints.maxWidth - 36 - 16, // width 36, padding 16 right
              constraints.maxHeight - 36 - 80, // height 36, padding 80 from bottom
            );
            _isInitialized = true;
          }

          return Stack(
            children: [
              widget.child,
              if (showFab && _fabPosition != null)
                Positioned(
                  left: _fabPosition!.dx,
                  top: _fabPosition!.dy,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        // Keep within screen bounds safely
                        double newX = _fabPosition!.dx + details.delta.dx;
                        double newY = _fabPosition!.dy + details.delta.dy;
                        newX = newX.clamp(0.0, constraints.maxWidth - 36.0);
                        newY = newY.clamp(0.0, constraints.maxHeight - 36.0);
                        _fabPosition = Offset(newX, newY);
                      });
                    },
                    onTap: () {
                      context.push('/ai-chat');
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          )
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'web/screen.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
            ],
          );
        }
      ),
      bottomNavigationBar: const _GlassBottomNavigationBar(),
    );
  }
}

class _GlassBottomNavigationBar extends StatefulWidget {
  const _GlassBottomNavigationBar();

  @override
  State<_GlassBottomNavigationBar> createState() => _GlassBottomNavigationBarState();
}

class _GlassBottomNavigationBarState extends State<_GlassBottomNavigationBar> {
  @override
  Widget build(BuildContext context) {
    final String location = GoRouterState.of(context).uri.toString();

    int activeIndex = 0;
    if (location == '/bookings') {
      activeIndex = 1;
    } else if (location == '/messages') {
      activeIndex = 2;
    } else if (location == '/settings') {
      activeIndex = 3;
    } else if (location == '/profile') {
      activeIndex = 4;
    }

    final List<(IconData, String, String)> navItems = [
      (Icons.home_outlined, 'Home', '/'),
      (Icons.access_time_rounded, 'Bookings', '/bookings'),
      (Icons.chat_bubble_outline_rounded, 'Messages', '/messages'),
      (Icons.settings_outlined, 'Settings', '/settings'),
      (Icons.person_outline_rounded, 'Profile', '/profile'),
    ];

    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final double barHeight = 65.0 + bottomPadding;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final itemWidth = totalWidth / navItems.length;
        final targetCenterX = (activeIndex * itemWidth) + (itemWidth / 2);

        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: targetCenterX, end: targetCenterX),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          builder: (context, currentCenterX, child) {
            return Container(
              height: barHeight + 20, // Extra space for floating active button
              color: Colors.transparent,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Curved painted background
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    top: 20, // Offset to make room for floating button
                    child: CustomPaint(
                      painter: _BottomNavCurvePainter(
                        centerX: currentCenterX,
                        color: Colors.black,
                      ),
                    ),
                  ),

                  // Floating circular active button
                  Positioned(
                    left: currentCenterX - 28,
                    top: 2, // Positions inside the curve notch
                    child: GestureDetector(
                      onTap: () {
                        final route = navItems[activeIndex].$3;
                        context.go(route);
                      },
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          color: Color(0xFFA3E635), // Accent Lime Green
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            navItems[activeIndex].$1,
                            color: Colors.black,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom navigation icon buttons
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: bottomPadding,
                    height: 65,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(navItems.length, (index) {
                        final isSelected = index == activeIndex;
                        return SizedBox(
                          width: itemWidth,
                          height: 65,
                          child: isSelected
                              ? const SizedBox.shrink() // Underneath the floating active button
                              : IconButton(
                                  icon: Icon(
                                    navItems[index].$1,
                                    color: Colors.white60,
                                    size: 26,
                                  ),
                                  onPressed: () {
                                    context.go(navItems[index].$3);
                                  },
                                ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _BottomNavCurvePainter extends CustomPainter {
  final double centerX;
  final Color color;

  _BottomNavCurvePainter({required this.centerX, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    // Top-left corner
    const cornerRadius = 24.0;
    path.moveTo(0, cornerRadius);
    path.quadraticBezierTo(0, 0, cornerRadius, 0);

    // Left flat edge to notch start
    final dipWidth = 84.0;
    final dipHeight = 32.0;
    final startDip = centerX - (dipWidth / 2);
    final endDip = centerX + (dipWidth / 2);

    path.lineTo(startDip, 0);

    // Draw smooth curved notch
    path.cubicTo(
      centerX - 24, 0,
      centerX - 28, dipHeight,
      centerX, dipHeight,
    );
    path.cubicTo(
      centerX + 28, dipHeight,
      centerX + 24, 0,
      endDip, 0,
    );

    // Right flat edge to top-right corner
    path.lineTo(size.width - cornerRadius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, cornerRadius);

    // Bottom boundaries
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    // Shadow & paint
    canvas.drawShadow(path, Colors.black.withAlpha(102), 8.0, true);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BottomNavCurvePainter oldDelegate) {
    return oldDelegate.centerX != centerX || oldDelegate.color != color;
  }
}
