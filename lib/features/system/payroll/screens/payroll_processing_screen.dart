import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/services/payroll_pdf_service.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_gold_button.dart';
import '../../payroll/payroll_providers.dart';

class PayrollProcessingScreen extends ConsumerStatefulWidget {
  const PayrollProcessingScreen({super.key, required this.fileName});

  final String fileName;

  @override
  ConsumerState<PayrollProcessingScreen> createState() => _PayrollProcessingScreenState();
}

class _PayrollProcessingScreenState extends ConsumerState<PayrollProcessingScreen> {
  int _step = 0;
  String? _error;
  bool _running = true;

  static const _steps = [
    'Reading PDF structure',
    'Extracting selectable text',
    'Matching employees',
    'Validating extracted rows',
    'Preparing review',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final pending = ref.read(pendingPayrollFileProvider);
    if (pending == null) {
      setState(() {
        _running = false;
        _error = 'No PDF was supplied. Choose a payroll file first.';
      });
      return;
    }
    setState(() {
      _running = true;
      _error = null;
      _step = 0;
    });
    try {
      final employees = ref.read(appStateProvider).employees;
      setState(() => _step = 1);
      await Future<void>.delayed(Duration.zero);
      final extraction = PayrollPdfService.extract(
        bytes: pending.bytes,
        fileName: pending.name,
        employees: employees,
      );
      if (!mounted) return;
      setState(() => _step = 3);
      ref.read(extractedPayrollProvider.notifier).state = extraction;
      setState(() => _step = 4);
      if (!mounted) return;
      context.pushReplacement('${AppRoutes.system}/payroll/review');
    } on PayrollExtractionException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _running = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Extraction failed unexpectedly: $error';
        _running = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _error != null ? 0.0 : (_step / _steps.length).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: const Text('Processing Payroll')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          children: [
            MuallimCard(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: _error != null ? 1 : (_running ? progress : progress),
                          strokeWidth: 8,
                          color: _error != null ? AppColors.error : AppColors.primaryGold,
                          backgroundColor: AppColors.elevatedCard,
                        ),
                        Center(
                          child: Icon(
                            _error != null ? Icons.error_outline : Icons.picture_as_pdf,
                            color: _error != null ? AppColors.error : AppColors.primaryGold,
                            size: 30,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.fileName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _error == null
                        ? 'Reading selectable text and matching your employee records.'
                        : 'Extraction stopped. No payroll data was saved.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.mutedText),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              MuallimCard(
                borderColor: AppColors.error.withValues(alpha: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Could not extract payroll',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.secondaryText, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    MuallimGoldButton(
                      label: 'Try Another File',
                      onPressed: () => context.go('${AppRoutes.system}/payroll/generate'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => context.go('${AppRoutes.system}/payroll'),
                      child: const Text('Back to Payroll'),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 20),
              ...List.generate(_steps.length, (i) {
                final done = i < _step;
                final active = i == _step && _running;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MuallimCard(
                    padding: const EdgeInsets.all(14),
                    borderColor:
                        active ? AppColors.primaryGold.withValues(alpha: 0.5) : null,
                    child: Row(
                      children: [
                        Icon(
                          done
                              ? Icons.check_circle
                              : active
                                  ? Icons.timelapse
                                  : Icons.radio_button_unchecked,
                          color: done
                              ? AppColors.success
                              : active
                                  ? AppColors.primaryGold
                                  : AppColors.mutedText,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_steps[i])),
                        if (active)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryGold,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
