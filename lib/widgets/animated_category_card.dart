import 'package:flutter/material.dart';

class AnimatedCategoryCard extends StatefulWidget {
  final String iconUrl;
  final String title;
  final Color cardColor;
  final Color iconColor;
  final Color textColor;
  final Color glowColor;
  final double width;
  final double height;
  final VoidCallback? onTap;

  const AnimatedCategoryCard({
    super.key,
    required this.iconUrl,
    required this.title,
    this.width = 120,
    this.height = 160,
    this.cardColor = Colors.blue,
    this.iconColor = Colors.white,
    this.textColor = Colors.white,
    this.glowColor = Colors.white24,
    this.onTap,
  });

  @override
  State<AnimatedCategoryCard> createState() => _AnimatedCategoryCardState();
}

class _AnimatedCategoryCardState extends State<AnimatedCategoryCard>
    with SingleTickerProviderStateMixin {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.95),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _scale = 1.0),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutBack,
        child: Container(
          width: widget.width,
          height: widget.height,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: widget.glowColor,
                blurRadius: 7,
                spreadRadius: 1,
                offset: const Offset(0, 2),
              ),
            ],
            gradient: LinearGradient(
              colors: [
                widget.cardColor.withValues(alpha: 0.85),
                widget.cardColor.withValues(alpha: 0.65),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Image.network(
                  widget.iconUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(Icons.category, color: widget.iconColor, size: 60),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.title,
                style: TextStyle(
                  color: widget.textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
