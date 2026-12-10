import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
class CategoryIconWidget extends StatelessWidget {
  final String categoryName;
  final double size;
  final Color? color;
  final double? fontSize;

  const CategoryIconWidget({
    super.key,
    required this.categoryName,
    this.size = 24,
    this.color,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic>? match;
    try {
      match = globalUserCategories.firstWhere(
        (c) => c['key'].toString().toLowerCase() == categoryName.toLowerCase() ||
               c['name'].toString().toLowerCase() == categoryName.toLowerCase(),
        orElse: () => {},
      );
    } catch (_) {}

    if (match != null && match.isNotEmpty) {
      final customIconBase64 = match['customIconBase64'] as String?;
      if (customIconBase64 != null && customIconBase64.isNotEmpty) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.2),
          child: Image.memory(
            base64Decode(customIconBase64),
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      }

      if (match['iconCodePoint'] != null) {
        final iconData = IconData(
          match['iconCodePoint'] as int,
          fontFamily: (match['iconFontFamily'] as String?) ?? 'MaterialIcons',
        );
        Color iconColor = color ?? const Color(0xFFFF4757);
        if (color == null) {
          final type = (match['type'] as String?) ?? 'expense';
          if (type == 'income') {
            iconColor = const Color(0xFF00D68F);
          } else if (type == 'both') {
            iconColor = const Color(0xFF1A73E8);
          } else {
            iconColor = const Color(0xFFFF4757);
          }
        }
        return Icon(
          iconData,
          size: size,
          color: iconColor,
        );
      }

      final emoji = match['emoji'] as String?;
      if (emoji != null && emoji.isNotEmpty) {
        return Text(
          emoji,
          style: TextStyle(fontSize: fontSize ?? (size * 0.8)),
        );
      }
    }

    // Default fallback icons based on default categories
    IconData? defaultIcon;
    String? defaultEmoji;

    switch (categoryName.toLowerCase()) {
      case 'semua pengeluaran':
        defaultEmoji = '📊';
        break;
      case 'semua pemasukan':
        defaultEmoji = '💰';
        break;
      case 'food':
        defaultIcon = Icons.restaurant_rounded;
        break;
      case 'fashion':
        defaultIcon = Icons.checkroom_rounded;
        break;
      case 'entertainment':
        defaultIcon = Icons.sports_esports_rounded;
        break;
      case 'transport':
        defaultIcon = Icons.directions_car_rounded;
        break;
      case 'tech':
        defaultIcon = Icons.computer_rounded;
        break;
      case 'shopping':
        defaultIcon = Icons.shopping_bag_rounded;
        break;
      case 'savings':
        defaultIcon = Icons.savings_rounded;
        break;
      case 'health':
        defaultIcon = Icons.favorite_rounded;
        break;
      case 'income':
        defaultEmoji = '💰';
        break;
    }

    if (defaultIcon != null) {
      Color iconColor = color ?? const Color(0xFFFF4757);
      if (color == null) {
        if (categoryName.toLowerCase() == 'income' || categoryName.toLowerCase() == 'semua pemasukan') {
          iconColor = const Color(0xFF00D68F);
        } else {
          iconColor = const Color(0xFFFF4757);
        }
      }
      return Icon(
        defaultIcon,
        size: size,
        color: iconColor,
      );
    }

    return Text(
      defaultEmoji ?? getCategoryEmoji(categoryName),
      style: TextStyle(fontSize: fontSize ?? (size * 0.8)),
    );
  }
}

// ─── Animated Press Card ─────────────────────────────────────────────────────
// Wraps any child in a scale + fade press animation with ripple feedback.
class AnimatedPressCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final NectarTheme colors;
  const AnimatedPressCard({
    super.key,
    required this.child,
    required this.onTap,
    required this.colors,
  });
  @override
  State<AnimatedPressCard> createState() => AnimatedPressCardState();
}
class AnimatedPressCardState extends State<AnimatedPressCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedBuilder(
          animation: _scale,
          builder: (context, child) => Transform.scale(
            scale: _scale.value,
            child: child,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              splashColor: widget.colors.accent.withValues(alpha: 0.08),
              highlightColor: widget.colors.accent.withValues(alpha: 0.04),
              onTapDown: (_) => _ctrl.forward(),
              onTapCancel: () => _ctrl.reverse(),
              onTap: () {
                _ctrl.reverse();
                widget.onTap();
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: widget.colors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: widget.colors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: widget.colors.isDark ? 0.16 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
// ─── Animated Press Button ───────────────────────────────────────────────────
// Colored rounded button with a press-down scale animation.
class AnimatedPressButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color color;
  const AnimatedPressButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.color,
  });
  @override
  State<AnimatedPressButton> createState() => AnimatedPressButtonState();
}
class AnimatedPressButtonState extends State<AnimatedPressButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedBuilder(
          animation: _scale,
          builder: (context, child) => Transform.scale(
            scale: _scale.value,
            child: child,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              splashColor: Colors.white.withValues(alpha: 0.15),
              highlightColor: Colors.transparent,
              onTapDown: (_) => _ctrl.forward(),
              onTapCancel: () => _ctrl.reverse(),
              onTap: () {
                _ctrl.reverse();
                widget.onTap();
              },
              child: Container(
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.20),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassmorphicCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final Color? borderColor;
  final Color? fillColor;
  final double blur;
  final EdgeInsetsGeometry padding;
  final bool? isDark;

  const GlassmorphicCard({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.borderColor,
    this.fillColor,
    this.blur = 10.0,
    this.padding = const EdgeInsets.all(16.0),
    this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedDark = isDark ?? (Theme.of(context).brightness == Brightness.dark);
    final colors = NectarTheme(resolvedDark);
    final finalBorderColor =
        borderColor ?? colors.border.withValues(alpha: 0.65);
    final finalFillColor =
        fillColor ?? colors.card.withValues(alpha: resolvedDark ? 0.85 : 0.90);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter:
            ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: finalFillColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: finalBorderColor),
          ),
          child: child,
        ),
      ),
    );
  }
}

class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final bool? isDark;

  const ShimmerLoading({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8.0,
    this.isDark,
  });

  @override
  State<ShimmerLoading> createState() =>
      _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _animation =
        Tween<double>(begin: -1.0, end: 2.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedDark = widget.isDark ?? (Theme.of(context).brightness == Brightness.dark);
    final colors = NectarTheme(resolvedDark);
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.card.withValues(alpha: 0.6),
                colors.border.withValues(alpha: 0.45),
                colors.card.withValues(alpha: 0.6),
              ],
              stops: [
                math.max(
                    0.0,
                    math.min(
                        1.0, _animation.value - 0.5)),
                math.max(
                    0.0,
                    math.min(1.0, _animation.value)),
                math.max(
                    0.0,
                    math.min(
                        1.0, _animation.value + 0.5)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class RadialRevealClipper extends CustomClipper<Path> {
  final double fraction;
  final Offset center;

  RadialRevealClipper({required this.fraction, required this.center});

  @override
  Path getClip(Size size) {
    final path = Path();
    final maxRadius = math.sqrt(size.width * size.width + size.height * size.height);
    final radius = maxRadius * fraction;
    path.addOval(Rect.fromCircle(center: center, radius: radius));
    return path;
  }

  @override
  bool shouldReclip(covariant RadialRevealClipper oldClipper) {
    return oldClipper.fraction != fraction || oldClipper.center != center;
  }
}
