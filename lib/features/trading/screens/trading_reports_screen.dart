import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';

class TradingReportsScreen extends StatelessWidget {
  const TradingReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Trading Reports')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
      MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const MuallimSectionHeader(title: 'Investment vs Profit'), const SizedBox(height: 12), SizedBox(height: 220, child: BarChart(BarChartData(borderData: FlBorderData(show:false), gridData: const FlGridData(show:false), titlesData: const FlTitlesData(leftTitles: AxisTitles(sideTitles: SideTitles(showTitles:false)), topTitles: AxisTitles(sideTitles: SideTitles(showTitles:false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles:false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles:true, getTitlesWidget: _bottom))), barGroups: [for (int i=0;i<4;i++) BarChartGroupData(x:i, barsSpace:4, barRods:[BarChartRodData(toY: 20.0+i*8, color: AppColors.info, width: 10, borderRadius: BorderRadius.circular(4)), BarChartRodData(toY: 4.0+i*2, color: AppColors.success, width: 10, borderRadius: BorderRadius.circular(4))])])))])),
      const SizedBox(height: 16),
      MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [MuallimSectionHeader(title: 'Summary'), SizedBox(height: 12), _Row('Total Investment', '\$125,980'), _Row('Shipping Expenses', '\$8,400'), _Row('Customs & Clearance', '\$14,600'), _Row('Sales Revenue', '\$59,500'), _Row('Realized Profit', '\$8,100')])),
    ]));
  }
  static Widget _bottom(double v, TitleMeta meta) { const labels=['Q1','Q2','Q3','Q4']; final i=v.toInt(); return Padding(padding: const EdgeInsets.only(top:8), child: Text(i>=0&&i<labels.length?labels[i]:'', style: const TextStyle(color: AppColors.mutedText, fontSize: 10))); }
}
class _Row extends StatelessWidget { const _Row(this.l,this.v); final String l,v; @override Widget build(BuildContext context)=>Padding(padding: const EdgeInsets.symmetric(vertical:8), child: Row(children:[Expanded(child: Text(l, style: const TextStyle(color: AppColors.mutedText))), Text(v, style: const TextStyle(fontWeight: FontWeight.w600))])); }
