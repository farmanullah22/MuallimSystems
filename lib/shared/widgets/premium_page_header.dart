import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Consistent page header for every module: eyebrow, editorial title,
/// subtitle and a compact command cluster (actions, notifications, avatar).
class PremiumPageHeader extends StatelessWidget {
  const PremiumPageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.actions = const [],
    this.avatarText = 'MO',
    this.onProfileTap,
    this.onNotificationsTap,
    this.showNotificationDot = true,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final List<Widget> actions;
  final String avatarText;
  final VoidCallback? onProfileTap;
  final VoidCallback? onNotificationsTap;
  final bool showNotificationDot;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 680;
        final titleStyle = AppTextStyles.h1.copyWith(
          fontSize: compact ? 25 : 30,
        );

        final eyebrowRow = eyebrow == null
            ? null
            : Row(
                children: [
                  Container(
                    width: 16,
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      eyebrow!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.overline.copyWith(
                        color: AppColors.deepGold,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                ],
              );

        final commands = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onNotificationsTap != null) ...[
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                onTap: onNotificationsTap!,
                showDot: showNotificationDot,
              ),
              const SizedBox(width: 10),
            ],
            _HeaderAvatar(text: avatarText, onTap: onProfileTap),
          ],
        );

        final titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: titleStyle,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ],
        );

        if (compact) {
          // Keep the profile and notification controls in a dedicated top row
          // on phones so a long greeting can never push them off-screen.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: eyebrowRow ?? const SizedBox.shrink()),
                  commands,
                ],
              ),
              const SizedBox(height: 12),
              titleBlock,
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(spacing: 10, runSpacing: 10, children: actions),
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrowRow != null) ...[
                    eyebrowRow,
                    const SizedBox(height: 10),
                  ],
                  titleBlock,
                ],
              ),
            ),
            const SizedBox(width: 12),
            for (final action in actions) ...[
              action,
              const SizedBox(width: 10),
            ],
            commands,
          ],
        );
      },
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Icon(icon, size: 21, color: AppColors.primaryText),
            ),
          ),
        ),
        if (showDot)
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.primaryGold,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBackground, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({required this.text, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [
              AppColors.lightGold,
              AppColors.primaryGold,
              AppColors.secondaryGold,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGold.withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF1A1405),
              fontWeight: FontWeight.w800,
              fontSize: 13,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ),
    );
  }
}
