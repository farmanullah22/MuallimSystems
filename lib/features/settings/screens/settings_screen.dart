import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_router.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';
import '../../../shared/widgets/premium_action_tile.dart';
import '../../../shared/widgets/premium_page_header.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _account = [
    _SettingLink('Owner Profile', 'Manage personal information', Icons.person_outline_rounded, '/more/profile', AppColors.info),
    _SettingLink('Business Information', 'Company details and branding', Icons.business_outlined, '/more/business', AppColors.primaryGold),
    _SettingLink('Global Reports', 'Consolidated analytics', Icons.bar_chart_rounded, '/more/reports', AppColors.success),
  ];

  static const _preferences = [
    _SettingLink('Currency Settings', 'Base currency and formatting', Icons.attach_money_rounded, '/more/currency', AppColors.primaryGold),
    _SettingLink('Exchange Rates', 'Manage conversion rates', Icons.currency_exchange_rounded, '/more/exchange-rates', AppColors.info),
    _SettingLink('Notification Settings', 'Alerts and reminders', Icons.notifications_outlined, '/more/notifications', AppColors.warning),
  ];

  static const _security = [
    _SettingLink('Security Settings', 'Password and security controls', Icons.security_outlined, '/more/security', AppColors.error),
    _SettingLink('Biometric Settings', 'Face ID / fingerprint', Icons.fingerprint_rounded, '/more/biometric', AppColors.info),
  ];

  static const _data = [
    _SettingLink('Backup & Restore', 'Protect your workspace data', Icons.backup_outlined, '/more/backup', AppColors.success),
    _SettingLink('Export Data', 'Export reports and records', Icons.file_download_outlined, '/more/export', AppColors.secondaryGold),
  ];

  static const _support = [
    _SettingLink('About Application', 'Version and app details', Icons.info_outline_rounded, '/more/about', AppColors.info),
    _SettingLink('Help & Support', 'Get assistance from the team', Icons.help_outline_rounded, '/more/help', AppColors.primaryGold),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundSheen),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1020;
            final gutter = constraints.maxWidth >= 760 ? 28.0 : 20.0;

            return ListView(
              padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 32),
              children: [
                PremiumPageHeader(
                  eyebrow: 'Workspace settings',
                  title: 'Settings & preferences',
                  subtitle: 'Manage your profile, company, security and data in one place',
                  onProfileTap: () => context.push('${AppRoutes.more}/profile'),
                  onNotificationsTap: () => context.push('/notifications'),
                ),
                const SizedBox(height: 24),
                _profileHero(context),
                const SizedBox(height: 28),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _group(context, 'Account', _account),
                            const SizedBox(height: 28),
                            _group(context, 'Security', _security),
                            const SizedBox(height: 28),
                            _group(context, 'Support', _support),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _group(context, 'Preferences', _preferences),
                            const SizedBox(height: 28),
                            _group(context, 'Data & storage', _data),
                            const SizedBox(height: 28),
                            _workspaceCard(),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  _group(context, 'Account', _account),
                  const SizedBox(height: 28),
                  _group(context, 'Preferences', _preferences),
                  const SizedBox(height: 28),
                  _group(context, 'Security', _security),
                  const SizedBox(height: 28),
                  _group(context, 'Data & storage', _data),
                  const SizedBox(height: 28),
                  _group(context, 'Support', _support),
                  const SizedBox(height: 28),
                  _workspaceCard(),
                ],
                const SizedBox(height: 28),
                _logout(context),
                const SizedBox(height: 22),
                const Center(
                  child: Text(
                    'Muallim Group  ·  Business Suite  ·  v1.1.0',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 11),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _profileHero(BuildContext context) {
    return MuallimCard(
      gradient: AppColors.inkGradient,
      borderColor: AppColors.primaryGold.withValues(alpha: 0.28),
      padding: const EdgeInsets.all(24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final editButton = OutlinedButton.icon(
            onPressed: () => context.push('${AppRoutes.more}/profile'),
            icon: const Icon(Icons.edit_outlined, size: 15),
            label: const Text('Edit profile', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.lightGold,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              side: BorderSide(color: AppColors.primaryGold.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );

          final identity = Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.lightGold, AppColors.primaryGold, AppColors.secondaryGold],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGold.withValues(alpha: 0.30),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'MO',
                    style: TextStyle(color: Color(0xFF171104), fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Flexible(
                          child: Text(
                            'Muallim Owner',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppColors.onInk, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.30)),
                          ),
                          child: const Text(
                            'OWNER',
                            style: TextStyle(color: AppColors.brightGold, fontSize: 8.5, fontWeight: FontWeight.w700, letterSpacing: 1.3),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'owner@muallimgroup.com',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.onInkMuted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.shield_outlined, size: 12, color: AppColors.brightGold),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Primary owner  ·  Full workspace access',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppColors.onInkFaint, fontSize: 10.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          return compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    identity,
                    const SizedBox(height: 18),
                    SizedBox(width: double.infinity, child: editButton),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: identity),
                    const SizedBox(width: 20),
                    editButton,
                  ],
                );
        },
      ),
    );
  }

  Widget _group(BuildContext context, String title, List<_SettingLink> links) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MuallimSectionHeader(title: title),
        const SizedBox(height: 12),
        for (final link in links)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PremiumActionTile(
              title: link.title,
              subtitle: link.subtitle,
              icon: link.icon,
              accent: link.accent,
              onTap: () => context.push(link.route),
            ),
          ),
      ],
    );
  }

  Widget _workspaceCard() {
    return MuallimCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.softGoldBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.18)),
                ),
                child: const Icon(Icons.workspaces_outline, size: 18, color: AppColors.deepGold),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Muallim Group workspace', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primaryText)),
                    SizedBox(height: 2),
                    Text('All modules enabled', style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
                  ],
                ),
              ),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppColors.success.withValues(alpha: 0.6), blurRadius: 6)],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: AppColors.borderSoft, height: 1),
          const SizedBox(height: 14),
          _workspaceRow('Plan', 'Owner edition'),
          const SizedBox(height: 10),
          _workspaceRow('Base currency', 'USD · US Dollar'),
          const SizedBox(height: 10),
          _workspaceRow('Team members', '4'),
          const SizedBox(height: 10),
          _workspaceRow('Data location', 'Local workspace'),
        ],
      ),
    );
  }

  Widget _workspaceRow(String label, String value) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.mutedText, fontSize: 12))),
        Text(value, style: const TextStyle(color: AppColors.primaryText, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _logout(BuildContext context) {
    return MuallimCard(
      padding: const EdgeInsets.all(20),
      borderColor: AppColors.error.withValues(alpha: 0.18),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.errorSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.logout_rounded, size: 18, color: AppColors.error),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sign out', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primaryText)),
                SizedBox(height: 2),
                Text('End this session on the current device', style: TextStyle(fontSize: 11.5, color: AppColors.mutedText)),
              ],
            ),
          ),
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Sign out'),
                  content: const Text('Are you sure you want to sign out of Muallim Group?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Sign out', style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                ),
              );
              if (ok == true && context.mounted) context.go(AppRoutes.login);
            },
            child: const Text('Sign out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}

class _SettingLink {
  const _SettingLink(this.title, this.subtitle, this.icon, this.route, this.accent);

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Color accent;
}
