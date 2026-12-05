import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _filter = 'This Month';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports & Analytics')),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
        DropdownButtonFormField<String>(initialValue: _filter, decoration: const InputDecoration(labelText: 'Period'), items: const ['This Week','This Month','Last Month','Quarterly','Yearly','Custom Date Range'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_filter=v??_filter)),
        const SizedBox(height: 16),
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const MuallimSectionHeader(title: 'Income vs Expenses'), const SizedBox(height: 12), SizedBox(height: 220, child: LineChart(LineChartData(borderData: FlBorderData(show:false), gridData: const FlGridData(show:false), titlesData: const FlTitlesData(show:false), lineBarsData: [LineChartBarData(isCurved:true,color:AppColors.success,barWidth:3,dotData:const FlDotData(show:false),spots:const [FlSpot(0,10),FlSpot(1,12),FlSpot(2,11),FlSpot(3,14),FlSpot(4,13),FlSpot(5,16)]), LineChartBarData(isCurved:true,color:AppColors.error,barWidth:3,dotData:const FlDotData(show:false),spots:const [FlSpot(0,7),FlSpot(1,8),FlSpot(2,7.5),FlSpot(3,9),FlSpot(4,8.5),FlSpot(5,10)])])))])),
        const SizedBox(height: 16),
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const MuallimSectionHeader(title: 'Category Distribution'), const SizedBox(height: 12), SizedBox(height: 220, child: PieChart(PieChartData(sections: [PieChartSectionData(value:40,color:AppColors.primaryGold,title:'40%'), PieChartSectionData(value:25,color:AppColors.info,title:'25%'), PieChartSectionData(value:20,color:AppColors.success,title:'20%'), PieChartSectionData(value:15,color:AppColors.error,title:'15%')], centerSpaceRadius: 40)))])),
        const SizedBox(height: 16),
        MuallimCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [MuallimSectionHeader(title: 'Consolidated Summary'), SizedBox(height: 12), _R('Personal Net', '\$4,819.50', false), _R('Muallim System Net', '\$8,170.00', false), _R('Trading Realized Profit', '\$8,100.00', false), Divider(height: 24), _R('Consolidated Position', '\$21,089.50', true)])),
        const SizedBox(height: 12),
        const Text('Note: Consolidated figures use recorded exchange rates. Original transaction currencies are preserved.', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
      ]),
    );
  }
}
class _R extends StatelessWidget { const _R(this.l,this.v,this.highlight); final String l,v; final bool highlight; @override Widget build(BuildContext context)=>Padding(padding: const EdgeInsets.symmetric(vertical:6), child: Row(children:[Expanded(child: Text(l, style: TextStyle(color: highlight?AppColors.primaryText:AppColors.mutedText, fontWeight: highlight?FontWeight.w700:FontWeight.w400))), Text(v, style: TextStyle(color: highlight?AppColors.primaryGold:AppColors.primaryText, fontWeight: FontWeight.w700))])); }
