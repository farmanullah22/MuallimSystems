import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class MuallimStatusBadge extends StatelessWidget {
  const MuallimStatusBadge({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? _colorFor(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: c, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.1),
          ),
        ],
      ),
    );
  }

  Color _colorFor(String value) {
    final v = value.toLowerCase();
    if (v.contains('active') || v.contains('paid') || v.contains('approved') || v.contains('delivered') || v.contains('sold') || v.contains('completed') || v.contains('profit')) {
      return AppColors.success;
    }
    if (v.contains('pending') || v.contains('transit') || v.contains('processing') || v.contains('warehouse') || v.contains('draft') || v.contains('port') || v.contains('leave')) {
      return AppColors.warning;
    }
    if (v.contains('error') || v.contains('failed') || v.contains('overdue') || v.contains('inactive') || v.contains('cancel')) {
      return AppColors.error;
    }
    return AppColors.info;
  }
}
