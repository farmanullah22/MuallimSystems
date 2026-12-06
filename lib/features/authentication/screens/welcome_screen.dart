import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routing/app_router.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(gradient: AppColors.goldGradient, borderRadius: BorderRadius.circular(20)),
                child: Padding(padding: const EdgeInsets.all(10), child: Image.asset('assets/images/logo.png', fit: BoxFit.contain)),
              ),
              const SizedBox(height: 24),
              ShaderMask(
                shaderCallback: (r) => AppColors.goldGradient.createShader(r),
                child: const Text('Muallim Group', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(height: 12),
              const Text('Premium business management for your personal finances, company operations, and international trading.', style: TextStyle(color: AppColors.secondaryText, fontSize: 15, height: 1.6)),
              const SizedBox(height: 32),
              _feature(Icons.account_balance_wallet_outlined, 'Personal Finance', 'Track income, expenses, budgets, and reports.'),
              _feature(Icons.business_center_outlined, 'Muallim System', 'Manage employees, payroll, documents, and company finances.'),
              _feature(Icons.directions_car_filled_outlined, 'Muallim Trading', 'Monitor vehicles, containers, shipments, and profit.'),
              const SizedBox(height: 32),
              MuallimGoldButton(label: 'Sign In', onPressed: () => context.go(AppRoutes.login)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => context.go(AppRoutes.setup), child: const Text('Initial Setup')),
              const SizedBox(height: 12),
              const Center(child: Text(AppStrings.tagline, style: TextStyle(color: AppColors.mutedText))),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feature(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: AppColors.primaryGold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: AppColors.primaryGold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primaryText)),
              Text(subtitle, style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
            ]),
          ),
        ],
      ),
    );
  }
}
