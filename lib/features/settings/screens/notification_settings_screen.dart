import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class NotificationSettingsScreen extends StatefulWidget { const NotificationSettingsScreen({super.key}); @override State<NotificationSettingsScreen> createState()=>_NotificationSettingsScreenState(); }
class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> { bool payroll=true, shipments=true, expenses=true, reports=false; @override Widget build(BuildContext context){ return Scaffold(appBar: AppBar(title: const Text('Notification Settings')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[MuallimCard(child: Column(children:[SwitchListTile(value:payroll,onChanged:(v)=>setState(()=>payroll=v),title: const Text('Payroll reminders')), SwitchListTile(value:shipments,onChanged:(v)=>setState(()=>shipments=v),title: const Text('Shipment updates')), SwitchListTile(value:expenses,onChanged:(v)=>setState(()=>expenses=v),title: const Text('Expense alerts')), SwitchListTile(value:reports,onChanged:(v)=>setState(()=>reports=v),title: const Text('Weekly report summary'))]))])); }}
