import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          MuallimCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Support', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text(
                  'This is an offline/local build. There is no in-app email sender, live chat, ticket system, or remote support connection.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.5),
                ),
                SizedBox(height: 10),
                Text(
                  'For help, use the FAQs below and keep a local JSON backup before major changes (Settings > Backup & Restore).',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _Faq(
            question: 'Where is my data stored?',
            answer: 'Your workspace data is stored locally on this device. Muallim Group does not sync to cloud in this build.',
          ),
          const _Faq(
            question: 'How do I back up my data?',
            answer: 'Go to Settings > Backup & Restore and create a JSON backup. Save it somewhere safe. Restore replaces current local workspace data with the selected backup file.',
          ),
          const _Faq(
            question: 'Why do currency conversions need exchange rates?',
            answer: 'When a record uses a currency different from your base currency, the app needs a manual exchange rate for the date. Historical records keep their original captured amounts; rates are used for conversion/reporting.',
          ),
          const _Faq(
            question: 'Can I change my password?',
            answer: 'Yes. Go to Settings > Security Settings. You must enter your current local password to set a new one.',
          ),
          const _Faq(
            question: 'What if I forget my password?',
            answer: 'Use your recovery code on the password recovery flow. Recovery codes are shown only when generated. If you regenerate a code, the old one stops working.',
          ),
          const _Faq(
            question: 'Does biometric sign-in work everywhere?',
            answer: 'Only where the device/platform supports biometrics and you have enrolled fingerprint/face in the OS. If unavailable, use your password.',
          ),
          const _Faq(
            question: 'Are notifications sent to email or phone?',
            answer: 'No. Notification toggles are local preferences only. No push, email, or SMS delivery is implemented.',
          ),
          const _Faq(
            question: 'How do I export reports/data?',
            answer: 'Use Settings > Export Data for CSV/Excel/PDF exports, or use Backup & Restore for a full JSON backup. Files are saved only to the location you choose.',
          ),
        ],
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MuallimCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            iconColor: AppColors.primaryGold,
            collapsedIconColor: AppColors.mutedText,
            title: Text(question, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  answer,
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
