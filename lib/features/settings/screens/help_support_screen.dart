import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class HelpSupportScreen extends StatelessWidget { const HelpSupportScreen({super.key}); @override Widget build(BuildContext context){ return Scaffold(appBar: AppBar(title: const Text('Help & Support')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[MuallimCard(child: Column(children: const [ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.email_outlined, color: AppColors.primaryGold), title: Text('Email Support'), subtitle: Text('support@muallimgroup.com')), ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.phone_outlined, color: AppColors.primaryGold), title: Text('Phone Support'), subtitle: Text('+353 00 000 0000')), ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.article_outlined, color: AppColors.primaryGold), title: Text('Documentation'), subtitle: Text('Guides and best practices for Muallim Group'))]))])); }}
