import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';

class PersonalReportsScreen extends StatefulWidget {
  const PersonalReportsScreen({super.key});
  @override
  State<PersonalReportsScreen> createState() => _PersonalReportsScreenState();
}

class _PersonalReportsScreenState extends State<PersonalReportsScreen> {
  String _period = 'Monthly';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Personal Reports')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          DropdownButtonFormField<String>(initialValue: _period, decoration: const InputDecoration(labelText: 'Period'), items: const ['Weekly', 'Monthly', 'Yearly'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _period = v ?? 'Monthly')),
          const SizedBox(height: 16),
          MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const MuallimSectionHeader(title: 'Income vs Expenses'),
            const SizedBox(height: 16),
            SizedBox(height: 220, child: BarChart(BarChartData(borderData: FlBorderData(show: false), gridData: const FlGridData(show: false), titlesData: FlTitlesData(leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) { const m = ['Jan','Feb','Mar','Apr','May','Jun']; final i=v.toInt(); return Padding(padding: const EdgeInsets.only(top:8), child: Text(i>=0&&i<m.length?m[i]:'', style: const TextStyle(color: AppColors.mutedText,fontSize: 10))); }))), barGroups: List.generate(6, (i) => BarChartGroupData(x: i, barsSpace: 4, barRods: [BarChartRodData(toY: 8.0+i, color: AppColors.success, width: 10, borderRadius: BorderRadius.circular(4)), BarChartRodData(toY: 5.0+(i*0.7), color: AppColors.error, width: 10, borderRadius: BorderRadius.circular(4))]))))),
          ])),
          const SizedBox(height: 16),
          MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const MuallimSectionHeader(title: 'Spending Trend'),
            const SizedBox(height: 16),
            SizedBox(height: 200, child: LineChart(LineChartData(borderData: FlBorderData(show: false), gridData: const FlGridData(show: false), titlesData: const FlTitlesData(show: false), lineBarsData: [LineChartBarData(isCurved: true, color: AppColors.primaryGold, barWidth: 3, dotData: const FlDotData(show: false), spots: const [FlSpot(0,3),FlSpot(1,4),FlSpot(2,3.5),FlSpot(3,5),FlSpot(4,4.5),FlSpot(5,6)])]))),
          ])),
          const SizedBox(height: 16),
          Row(children: [Expanded(child: OutlinedButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF export prepared (mock).'))), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Export PDF'))), const SizedBox(width: 12), Expanded(child: OutlinedButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Excel export prepared (mock).'))), icon: const Icon(Icons.table_chart_outlined), label: const Text('Export Excel')))]),
        ],
      ),
    );
  }
}
