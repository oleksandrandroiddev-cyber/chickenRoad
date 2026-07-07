import 'package:flutter/material.dart';
import '../assets.dart';
import '../theme.dart';

enum NeonVariant { primary, secondary }

/// Primary/secondary CTA. Primary uses the AI button_cta background under a
/// warm road-sign gradient overlay; press animates a scale-down.
class NeonButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final NeonVariant variant;
  final VoidCallback onTap;

  const NeonButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.variant = NeonVariant.primary,
  });

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    lowerBound: 0.0,
    upperBound: 0.06,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool primary = widget.variant == NeonVariant.primary;
    final double height = primary ? 60 : 48;

    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(
            widget.icon,
            size: 28,
            color: primary ? AppColors.bgDeep : AppColors.textPrimary,
          ),
          const SizedBox(width: 10),
        ],
        Text(
          widget.label,
          style: TextStyle(
            fontSize: primary ? 20 : 16,
            height: 28 / (primary ? 20 : 16),
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
            color: primary ? AppColors.bgDeep : AppColors.textPrimary,
          ),
        ),
      ],
    );

    return GestureDetector(
      onTapDown: (_) => _c.forward(),
      onTapUp: (_) => _c.reverse(),
      onTapCancel: () => _c.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) =>
            Transform.scale(scale: 1.0 - _c.value, child: child),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: primary
                ? const LinearGradient(
                    colors: [AppColors.yellow, AppColors.magentaLight],
                  )
                : null,
            color: primary ? null : Colors.white.withValues(alpha: 0.06),
            border: primary
                ? null
                : Border.all(color: AppColors.magenta.withValues(alpha: 0.42)),
            boxShadow: primary
                ? [
                    BoxShadow(
                      color: AppColors.magenta.withValues(alpha: 0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: primary
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      AppAssets.buttonCta,
                      fit: BoxFit.cover,
                      color: AppColors.yellow.withValues(alpha: 0.24),
                      colorBlendMode: BlendMode.srcOver,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.yellow.withValues(alpha: 0.92),
                            AppColors.magentaLight.withValues(alpha: 0.85),
                          ],
                        ),
                      ),
                    ),
                    Center(child: content),
                  ],
                )
              : Center(child: content),
        ),
      ),
    );
  }
}
