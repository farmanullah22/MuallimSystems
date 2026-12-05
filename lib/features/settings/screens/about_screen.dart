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
                const SizedBox(height: 16),
                const Text('Version 1.0.0+1', style: TextStyle(color: AppColors.secondaryText)),
                const SizedBox(height: 8),
                const Text('A premium business and financial management application for personal finance, company operations, and international trading.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.secondaryText)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
