import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../shared/widgets/muallim_card.dart';

class PayrollProcessingScreen extends StatefulWidget {
  const PayrollProcessingScreen({super.key, required this.fileName});
  final String fileName;
  @override
  State<PayrollProcessingScreen> createState() => _PayrollProcessingScreenState();
}

class _PayrollProcessingScreenState extends State<PayrollProcessingScreen> {
  int _step = 0;
  final _steps = const ['Uploading PDF', 'Reading document', 'Extracting employee information', 'Matching employee records', 'Calculating salaries', 'Preparing payroll'];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 900), (t) {
      if (!mounted) return;
      setState(() => _step++);
      if (_step >= _steps.length) {
        t.cancel();
        context.go('${AppRoutes.system}/payroll/review');
      }
    });
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final progress = (_step / _steps.length).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: const Text('Processing Payroll')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(children: [
          MuallimCard(child: Column(children: [
            const SizedBox(height: 8),
            SizedBox(width: 90, height: 90, child: Stack(fit: StackFit.expand, children: [CircularProgressIndicator(value: progress == 0 ? null : progress, strokeWidth: 8, color: AppColors.primaryGold, backgroundColor: AppColors.elevatedCard), Center(child: Text('${(progress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w700)))])),
            const SizedBox(height: 16),
            Text(widget.fileName, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            const Text('AI extraction in progress. Review before approval.', style: TextStyle(color: AppColors.mutedText)),
          ])),
          const SizedBox(height: 20),
          ...List.generate(_steps.length, (i) {
            final done = i < _step;
            final active = i == _step;
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: MuallimCard(padding: const EdgeInsets.all(14), borderColor: active ? AppColors.primaryGold.withValues(alpha: 0.5) : null, child: Row(children: [Icon(done ? Icons.check_circle : active ? Icons.timelapse : Icons.radio_button_unchecked, color: done ? AppColors.success : active ? AppColors.primaryGold : AppColors.mutedText), const SizedBox(width: 12), Expanded(child: Text(_steps[i])), if (active) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGold))])));
          }),
        ]),
      ),
    );
  }
}
