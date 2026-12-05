import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_shadows.dart';

class MuallimGoldButton extends StatefulWidget {
  const MuallimGoldButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expand;

  @override
  State<MuallimGoldButton> createState() => _MuallimGoldButtonState();
}

class _MuallimGoldButtonState extends State<MuallimGoldButton> {
  bool _pressed = false;
  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: _enabled ? 1 : 0.55,
      child: AnimatedScale(
        scale: _pressed && _enabled ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: 52,
          width: widget.expand ? double.infinity : null,
          decoration: BoxDecoration(
            gradient: _enabled ? AppColors.goldGradient : null,
            color: _enabled ? null : AppColors.elevatedCard,
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
            boxShadow: _enabled ? AppShadows.goldGlow(alpha: 0.22) : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _enabled ? widget.onPressed : null,
              onHighlightChanged: (v) => setState(() => _pressed = v),
              borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
              child: Center(
                child: widget.isLoading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFF1A1405)))
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(widget.icon, size: 18, color: const Color(0xFF1A1405)),
                            const SizedBox(width: 8),
                          ],
                          Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF1A1405))),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
