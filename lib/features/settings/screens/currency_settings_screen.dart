import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class CurrencySettingsScreen extends StatefulWidget { const CurrencySettingsScreen({super.key}); @override State<CurrencySettingsScreen> createState()=>_CurrencySettingsScreenState(); }
class _CurrencySettingsScreenState extends State<CurrencySettingsScreen> { String _base='USD'; bool _showOriginal=true; @override Widget build(BuildContext context){ return Scaffold(appBar: AppBar(title: const Text('Currency Settings')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[MuallimCard(child: Column(children:[DropdownButtonFormField<String>(initialValue:_base, decoration: const InputDecoration(labelText:'Base Currency'), items: const ['USD','EUR','PKR','JPY'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged:(v)=>setState(()=>_base=v??'USD')), SwitchListTile(value:_showOriginal, onChanged:(v)=>setState(()=>_showOriginal=v), title: const Text('Show original transaction currency'), contentPadding: EdgeInsets.zero)]))])); }}
