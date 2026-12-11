import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About Application')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              children: [
                Image.asset('assets/images/logo.png', width: 72, height: 72, fit: BoxFit.contain),
                const SizedBox(height: 12),
                const Text('Muallim Group', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Manage. Grow. Succeed.', style: TextStyle(color: AppColors.mutedText)),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.softGoldBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.25)),
                  ),
                  child: const Text(
                    'Offline build',
                    style: TextStyle(color: AppColors.deepGold, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Runtime package version metadata is not available in this build (package_info is not configured).',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.faintText, fontSize: 11.5, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _SectionTitle('What this app is'),
                SizedBox(height: 8),
                Text(
                  'Muallim Group is a local business workspace for personal finance, company operations, payroll records, trading vehicles, containers, documents, and reports.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.5),
                ),
                SizedBox(height: 16),
                _SectionTitle('Offline / local-only'),
                SizedBox(height: 8),
                _Bullet('Data is stored locally on this device (offline-first).'),
                _Bullet('No cloud sync, no online account, and no automatic backup service.'),
                _Bullet('No email/SMS/push delivery is implemented.'),
                _Bullet('No online payments, banking integrations, or OCR services are implemented.'),
                _Bullet('Exports/backups are created only when you choose a file/location.'),
                SizedBox(height: 16),
                _SectionTitle('Licensing note'),
                SizedBox(height: 8),
                Text(
                  'This project may include Syncfusion Flutter components. If you use Syncfusion packages, ensure your Syncfusion license/registration complies with Syncfusion\'s licensing terms for your use case.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryText));
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, size: 5, color: AppColors.primaryGold),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.45)),
          ),
        ],
      ),
    );
  }
}
