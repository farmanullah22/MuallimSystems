import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'muallim_card.dart';

/// A premium shortcut row used for quick access and settings navigation.
class PremiumActionTile extends StatelessWidget {
  const PremiumActionTile({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.accent = AppColors.primaryGold,
    this.onTap,
    this.trailing,
    this.dense = false,
  });

  final String title;
  final IconData icon;
  final String? subtitle;
  final Color accent;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return MuallimCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 16, vertical: dense ? 13 : 16),
      child: Row(
        children: [
          Container(
            width: dense ? 36 : 42,
            height: dense ? 36 : 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.14)),
            ),
            child: Icon(icon, color: accent, size: dense ? 17 : 19),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: dense ? 13.5 : 14.5, color: AppColors.primaryText),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing ??
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderSoft),
                ),
                child: const Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.secondaryText),
              ),
        ],
      ),
    );
  }
}
