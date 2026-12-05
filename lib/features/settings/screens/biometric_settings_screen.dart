import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class BiometricSettingsScreen extends StatefulWidget { const BiometricSettingsScreen({super.key}); @override State<BiometricSettingsScreen> createState()=>_BiometricSettingsScreenState(); }
class _BiometricSettingsScreenState extends State<BiometricSettingsScreen> { bool enabled=true; @override Widget build(BuildContext context){ return Scaffold(appBar: AppBar(title: const Text('Biometric Settings')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[MuallimCard(child: SwitchListTile(value:enabled,onChanged:(v)=>setState(()=>enabled=v),title: const Text('Enable biometric login'), subtitle: const Text('Use Face ID or fingerprint for secure access')))])); }}
