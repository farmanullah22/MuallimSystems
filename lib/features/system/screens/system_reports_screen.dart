import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';

class SystemReportsScreen extends StatelessWidget {
  const SystemReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('System Reports')),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const MuallimSectionHeader(title: 'Payroll Trend'), const SizedBox(height: 12), SizedBox(height: 200, child: LineChart(LineChartData(borderData: FlBorderData(show:false), gridData: const FlGridData(show:false), titlesData: const FlTitlesData(show:false), lineBarsData: [LineChartBarData(isCurved:true,color:AppColors.primaryGold,barWidth:3,dotData:const FlDotData(show:false),spots:const [FlSpot(0,5.6),FlSpot(1,5.8),FlSpot(2,5.9),FlSpot(3,6.0),FlSpot(4,5.98),FlSpot(5,6.1)])])))])),
        const SizedBox(height: 16),
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [MuallimSectionHeader(title: 'Summary'), SizedBox(height: 12), _Line(label:'Employee Reports', value:'4 active records'), _Line(label:'Monthly Expenses', value:'\$4,330.00'), _Line(label:'Company Income', value:'\$12,500.00'), _Line(label:'Profit & Loss', value:'\$8,170.00 net')])),
        const SizedBox(height: 16),
        Row(children: [Expanded(child: OutlinedButton.icon(onPressed: ()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF export prepared (mock).'))), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('PDF'))), const SizedBox(width:12), Expanded(child: OutlinedButton.icon(onPressed: ()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Excel export prepared (mock).'))), icon: const Icon(Icons.table_chart_outlined), label: const Text('Excel')))]),
      ]),
    );
  }
}

class _Line extends StatelessWidget { const _Line({required this.label, required this.value}); final String label; final String value; @override Widget build(BuildContext context)=>Padding(padding: const EdgeInsets.symmetric(vertical:8), child: Row(children:[Expanded(child: Text(label, style: const TextStyle(color: AppColors.mutedText))), Text(value, style: const TextStyle(fontWeight: FontWeight.w600))])); }
