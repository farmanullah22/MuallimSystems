import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';
class BusinessInfoScreen extends StatelessWidget { const BusinessInfoScreen({super.key}); @override Widget build(BuildContext context){ return Scaffold(appBar: AppBar(title: const Text('Business Information')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: const [MuallimCard(child: Column(children:[_Info('Business Name','Muallim Group'), _Info('Tagline','Manage. Grow. Succeed.'), _Info('Business Type','Business & Trading Management'), _Info('Location','Ireland / Pakistan'), _Info('Base Currency','USD')]))])); }}
class _Info extends StatelessWidget { const _Info(this.l,this.v); final String l,v; @override Widget build(BuildContext context)=>Padding(padding: const EdgeInsets.symmetric(vertical:8), child: Row(children:[Expanded(child: Text(l, style: const TextStyle(color: AppColors.mutedText))), Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w500)))])); }
