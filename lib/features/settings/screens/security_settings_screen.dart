import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class SecuritySettingsScreen extends StatelessWidget { const SecuritySettingsScreen({super.key}); @override Widget build(BuildContext context){ return Scaffold(appBar: AppBar(title: const Text('Security Settings')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[MuallimCard(child: Column(children:[TextField(obscureText:true, decoration: const InputDecoration(labelText:'Current Password')), const SizedBox(height:12), TextField(obscureText:true, decoration: const InputDecoration(labelText:'New Password')), const SizedBox(height:12), TextField(obscureText:true, decoration: const InputDecoration(labelText:'Confirm New Password')), const SizedBox(height:16), MuallimGoldButton(label:'Update Password', onPressed: ()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated (mock).'))))]))])); }}
