import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class ExchangeRateScreen extends StatelessWidget { const ExchangeRateScreen({super.key}); @override Widget build(BuildContext context){ final rates=[('USD','EUR','0.92'),('USD','PKR','278.50'),('USD','JPY','156.20'),('EUR','USD','1.09')]; return Scaffold(appBar: AppBar(title: const Text('Exchange Rates')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[const Text('Consolidated reports use recorded exchange rates. Original currencies are preserved.', style: TextStyle(color: AppColors.mutedText)), const SizedBox(height:16), ...rates.map((r)=>Padding(padding: const EdgeInsets.only(bottom:10), child: MuallimCard(padding: const EdgeInsets.all(14), child: Row(children:[Expanded(child: Text('${r.$1} → ${r.$2}', style: const TextStyle(fontWeight: FontWeight.w600))), Text(r.$3, style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w700))]))))])); }}
