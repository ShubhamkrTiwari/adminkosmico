import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants.dart';

class LiquidFloatingBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final bool isDark;

  const LiquidFloatingBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.isDark,
  });

  @override
  State<LiquidFloatingBar> createState() => _LiquidFloatingBarState();
}

class _LiquidFloatingBarState extends State<LiquidFloatingBar>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  late AnimationController _bubbleController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _bubbleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _bubbleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 75,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: widget.isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(35),
        boxShadow: [
          BoxShadow(
            color: (widget.isDark ? Colors.black : AppColors.primary)
                .withOpacity(0.15),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Liquid wave background
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(35),
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: LiquidWavePainter(
                      animation: _waveController,
                      isDark: widget.isDark,
                      selectedIndex: widget.currentIndex,
                    ),
                  );
                },
              ),
            ),
          ),
          // Navigation items
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.grid_view_rounded, 'Overview', 0),
              _buildNavItem(Icons.inventory_2_outlined, 'Products', 1),
              _buildNavItem(Icons.shopping_bag_outlined, 'Orders', 2),
              _buildNavItem(Icons.people_outline_rounded, 'Users', 3),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = widget.currentIndex == index;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => widget.onTap(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.all(isSelected ? 10 : 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (widget.isDark
                          ? AppColors.accent.withOpacity(0.3)
                          : AppColors.primary.withOpacity(0.15))
                      : Colors.transparent,
                  shape: BoxShape.circle,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: (widget.isDark ? AppColors.accent : AppColors.primary)
                                .withOpacity(0.4),
                            blurRadius: 15,
                            spreadRadius: 2,
                          ),
                        ]
                      : [],
                ),
                child: AnimatedScale(
                  scale: isSelected ? 1.15 : 1.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.elasticOut,
                  child: Icon(
                    icon,
                    color: isSelected
                        ? (widget.isDark ? AppColors.accent : AppColors.primary)
                        : (widget.isDark
                            ? Colors.white.withOpacity(0.5)
                            : Colors.grey.shade600),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedOpacity(
                opacity: isSelected ? 1.0 : 0.6,
                duration: const Duration(milliseconds: 300),
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? (widget.isDark ? AppColors.accent : AppColors.primary)
                        : (widget.isDark
                            ? Colors.white.withOpacity(0.5)
                            : Colors.grey.shade600),
                    height: 1.0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LiquidWavePainter extends CustomPainter {
  final Animation<double> animation;
  final bool isDark;
  final int selectedIndex;

  LiquidWavePainter({
    required this.animation,
    required this.isDark,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? AppColors.accent : AppColors.primary).withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final path = Path();
    final waveHeight = 20.0;
    final waveLength = size.width / 2;
    final phase = animation.value * 2 * pi;

    // Create wave effect
    path.moveTo(0, size.height);
    
    for (double x = 0; x <= size.width; x += 5) {
      final y = size.height -
          waveHeight * sin((x / waveLength) * 2 * pi + phase) * 0.5 -
          waveHeight * 0.3;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);

    // Draw bubbles
    final bubblePaint = Paint()
      ..color = (isDark ? AppColors.accent : AppColors.primary).withOpacity(0.08)
      ..style = PaintingStyle.fill;

    final random = Random(animation.value.toInt());
    for (int i = 0; i < 5; i++) {
      final bubbleX = (i * size.width / 4) + sin(animation.value * 2 + i) * 20;
      final bubbleY = size.height - 30 - cos(animation.value * 2 + i) * 15;
      final bubbleRadius = 3.0 + sin(animation.value * 3 + i) * 2;

      canvas.drawCircle(
        Offset(bubbleX.clamp(0.0, size.width), bubbleY.clamp(0.0, size.height)),
        bubbleRadius.clamp(1.0, 8.0),
        bubblePaint,
      );
    }
  }

  @override
  bool shouldRepaint(LiquidWavePainter oldDelegate) {
    return oldDelegate.animation != animation ||
        oldDelegate.isDark != isDark ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
