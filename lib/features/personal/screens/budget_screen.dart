import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_section_header.dart';
import '../../../shared/widgets/muallim_states.dart';
import 'personal_finance_utils.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  static const List<String> _periodTypes = ['Monthly', 'Yearly', 'Custom'];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final base = state.settings.baseCurrency;
    final budgets = [...state.budgets]
      ..sort((a, b) => a.endDate.compareTo(b.endDate));

    final totalBudget = budgets.fold<double>(
      0,
      (sum, budget) => sum + budgetAmountInBase(state, budget),
    );
    final totalSpent = budgets.fold<double>(
      0,
      (sum, budget) => sum + budgetSpent(state, budget),
    );
    final remaining = totalBudget - totalSpent;

    return Scaffold(
      appBar: AppBar(title: const Text('Budget Management')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGold,
        foregroundColor: const Color(0xFF1A1405),
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add_rounded),
      ),
      body: budgets.isEmpty
          ? MuallimEmptyState(
              icon: Icons.pie_chart_outline_rounded,
              title: 'No budgets yet',
              message: 'Create a budget to track personal spending by category and period.',
              actionLabel: 'Create budget',
              onAction: () => _openEditor(),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.screenPadding,
                AppSpacing.screenPadding,
                AppSpacing.xxxl * 2,
              ),
              children: [
                MuallimCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Budget overview',
                        style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        AppFormatters.currency(totalBudget, currency: base),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: AppColors.lightGold,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LinearProgressIndicator(
                        value: totalBudget <= 0
                            ? 0
                            : (totalSpent / totalBudget).clamp(0.0, 1.0),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: AppColors.elevatedCard,
                        color: totalSpent > totalBudget
                            ? AppColors.error
                            : AppColors.primaryGold,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.lg,
                        runSpacing: AppSpacing.xs,
                        children: [
                          Text(
                            'Spent ${AppFormatters.currency(totalSpent, currency: base)}',
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            totalSpent > totalBudget ? 'Over by ' : 'Remaining ',
                            style: TextStyle(
                              color: totalSpent > totalBudget
                                  ? AppColors.error
                                  : AppColors.success,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            AppFormatters.currency(remaining.abs(), currency: base),
                            style: TextStyle(
                              color: totalSpent > totalBudget
                                  ? AppColors.error
                                  : AppColors.success,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const MuallimSectionHeader(title: 'Category budgets'),
                const SizedBox(height: AppSpacing.md),
                ...budgets.map((budget) {
                  final amount = budgetAmountInBase(state, budget);
                  final spent = budgetSpent(state, budget);
                  final progress = amount <= 0 ? 0.0 : spent / amount;
                  final over = spent > amount;
                  final showOriginal = budget.currency != base;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _BudgetCard(
                      budget: budget,
                      amount: amount,
                      spent: spent,
                      progress: progress,
                      over: over,
                      base: base,
                      showOriginal: showOriginal,
                      onEdit: () => _openEditor(budget: budget),
                      onDelete: () => _delete(budget),
                    ),
                  );
                }),
              ],
            ),
    );
  }

  Future<void> _openEditor({Budget? budget}) async {
    final state = ref.read(appStateProvider);
    final expenseCategories = state.categories
        .where((category) => category.type == TransactionType.expense && !category.isArchived)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    if (expenseCategories.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Add an expense category first'),
          content: const Text(
            'Budgets track personal spending by category. Create an expense '
            'category in Personal → Categories before adding a budget.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    final nameController = TextEditingController(text: budget?.name ?? '');
    final amountController = TextEditingController(
      text: budget == null ? '' : budget.amount.toStringAsFixed(2),
    );
    final notesController = TextEditingController(text: budget?.notes ?? '');
    var categoryId = budget?.categoryId ?? expenseCategories.first.id;
    if (expenseCategories.every((c) => c.id != categoryId)) {
      categoryId = expenseCategories.first.id;
    }
    var currency = budget?.currency ?? state.settings.baseCurrency;
    if (!state.currencies.contains(currency)) currency = state.settings.baseCurrency;
    var periodType = _periodTypes.contains(budget?.periodType)
        ? budget!.periodType
        : 'Monthly';
    var startDate = budget?.startDate ?? _defaultStart(periodType);
    var endDate = budget?.endDate ?? _defaultEnd(periodType, startDate);
    String? error;
    var busy = false;

    final now = DateTime.now();
    String? validate() {
      if (nameController.text.trim().isEmpty) return 'Budget name is required.';
      final amount = double.tryParse(amountController.text.trim().replaceAll(',', ''));
      if (amount == null || amount <= 0) return 'Enter a budget amount greater than zero.';
      if (endDate.isBefore(startDate)) return 'The end date cannot be before the start date.';
      if (expenseCategories.every((c) => c.id != categoryId)) {
        return 'Choose a valid expense category.';
      }
      return null;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> pickStart() async {
            final picked = await showDatePicker(
              context: dialogContext,
              initialDate: startDate,
              firstDate: DateTime(2000),
              lastDate: DateTime(now.year + 20, 12, 31),
              helpText: 'Budget start date',
            );
            if (picked == null) return;
            setDialogState(() {
              startDate = picked;
              if (endDate.isBefore(startDate)) {
                endDate = _defaultEnd(periodType, startDate);
              }
            });
          }

          Future<void> pickEnd() async {
            final picked = await showDatePicker(
              context: dialogContext,
              initialDate: endDate.isBefore(startDate) ? startDate : endDate,
              firstDate: startDate,
              lastDate: DateTime(now.year + 20, 12, 31),
              helpText: 'Budget end date',
            );
            if (picked != null) setDialogState(() => endDate = picked);
          }

          Future<void> submit() async {
            final validation = validate();
            if (validation != null) {
              setDialogState(() => error = validation);
              return;
            }
            setDialogState(() {
              busy = true;
              error = null;
            });
            final category = expenseCategories.firstWhere((c) => c.id == categoryId);
            final amount = double.parse(amountController.text.trim().replaceAll(',', ''));
            final model = Budget(
              id: budget?.id ?? const Uuid().v4(),
              name: nameController.text.trim(),
              category: category.name,
              categoryId: category.id,
              amount: amount,
              currency: currency,
              startDate: startDate,
              endDate: endDate,
              periodType: periodType,
              notes: notesController.text.trim(),
              createdAt: budget?.createdAt,
              updatedAt: DateTime.now(),
            );
            try {
              final notifier = ref.read(appStateProvider.notifier);
              if (budget == null) {
                await notifier.addBudget(model);
              } else {
                await notifier.updateBudget(model);
              }
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            } on AppDataException catch (exception) {
              if (dialogContext.mounted) {
                setDialogState(() {
                  busy = false;
                  error = exception.message;
                });
              }
            } catch (exception) {
              if (dialogContext.mounted) {
                setDialogState(() {
                  busy = false;
                  error = 'Could not save the budget: $exception';
                });
              }
            }
          }

          return Dialog(
            insetPadding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            budget == null ? 'Create Budget' : 'Edit Budget',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: nameController,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: const InputDecoration(labelText: 'Budget name'),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            DropdownButtonFormField<String>(
                              key: ValueKey('budget-category-$categoryId'),
                              initialValue: categoryId,
                              decoration: const InputDecoration(labelText: 'Category'),
                              items: expenseCategories
                                  .map(
                                    (category) => DropdownMenuItem(
                                      value: category.id,
                                      child: Text(category.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: busy
                                  ? null
                                  : (value) => setDialogState(
                                        () => categoryId = value ?? categoryId,
                                      ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Builder(
                              builder: (fieldContext) {
                                final wideFields =
                                    MediaQuery.sizeOf(fieldContext).width >= 520;
                                final amountField = TextField(
                                  controller: amountController,
                                  keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(labelText: 'Amount'),
                                );
                                final currencyField = DropdownButtonFormField<String>(
                                  key: ValueKey('budget-currency-$currency'),
                                  initialValue: currency,
                                  decoration: const InputDecoration(labelText: 'Currency'),
                                  items: state.currencies
                                      .map(
                                        (value) => DropdownMenuItem(
                                          value: value,
                                          child: Text(value),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: busy
                                      ? null
                                      : (value) => setDialogState(
                                            () => currency =
                                                value ?? state.settings.baseCurrency,
                                          ),
                                );
                                if (!wideFields) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      amountField,
                                      const SizedBox(height: AppSpacing.lg),
                                      currencyField,
                                    ],
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: amountField),
                                    const SizedBox(width: AppSpacing.lg),
                                    Expanded(child: currencyField),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            DropdownButtonFormField<String>(
                              key: ValueKey('budget-period-$periodType'),
                              initialValue: periodType,
                              decoration: const InputDecoration(labelText: 'Period'),
                              items: _periodTypes
                                  .map(
                                    (value) => DropdownMenuItem(
                                      value: value,
                                      child: Text(value),
                                    ),
                                  )
                                  .toList(),
                              onChanged: busy
                                  ? null
                                  : (value) {
                                      final selected = value ?? 'Monthly';
                                      setDialogState(() {
                                        periodType = selected;
                                        if (selected == 'Monthly' || selected == 'Yearly') {
                                          startDate = _defaultStart(selected);
                                          endDate = _defaultEnd(selected, startDate);
                                        }
                                      });
                                    },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            InkWell(
                              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                              onTap: busy ? null : pickStart,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Start date',
                                  suffixIcon: Icon(Icons.calendar_today_outlined),
                                ),
                                child: Text(AppFormatters.date(startDate)),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            InkWell(
                              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                              onTap: busy ? null : pickEnd,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'End date',
                                  suffixIcon: Icon(Icons.calendar_today_outlined),
                                ),
                                child: Text(AppFormatters.date(endDate)),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            TextField(
                              controller: notesController,
                              maxLines: 2,
                              decoration: const InputDecoration(labelText: 'Notes (optional)'),
                            ),
                            if (error != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                error!,
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          child: busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(budget == null ? 'Create' : 'Save'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    nameController.dispose();
    amountController.dispose();
    notesController.dispose();
  }

  Future<void> _delete(Budget budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Budget'),
        content: Text('Delete "${budget.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(appStateProvider.notifier).deleteBudget(budget.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted "${budget.name}".')),
        );
      }
    } on AppDataException catch (error) {
      if (mounted) await _showError(error.message);
    } catch (error) {
      if (mounted) await _showError('Could not delete the budget: $error');
    }
  }

  Future<void> _showError(String message) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Something went wrong'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  DateTime _defaultStart(String periodType) {
    final now = DateTime.now();
    if (periodType == 'Yearly') return DateTime(now.year, 1, 1);
    return DateTime(now.year, now.month, 1);
  }

  DateTime _defaultEnd(String periodType, DateTime start) {
    if (periodType == 'Yearly') return DateTime(start.year, 12, 31);
    if (periodType == 'Monthly') return DateTime(start.year, start.month + 1, 0);
    return start.add(const Duration(days: 30));
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.amount,
    required this.spent,
    required this.progress,
    required this.over,
    required this.base,
    required this.showOriginal,
    required this.onEdit,
    required this.onDelete,
  });

  final Budget budget;
  final double amount;
  final double spent;
  final double progress;
  final bool over;
  final String base;
  final bool showOriginal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = over ? AppColors.error : AppColors.primaryGold;
    final remaining = amount - spent;
    return MuallimCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.savings_outlined, color: accent, size: 19),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${budget.category} · ${budget.periodType}',
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppFormatters.date(budget.startDate)} – ${AppFormatters.date(budget.endDate)}',
                      style: const TextStyle(color: AppColors.faintText, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit budget',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                tooltip: 'Delete budget',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.error),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Spent ${AppFormatters.currency(spent, currency: base)} / '
                  '${AppFormatters.currency(amount, currency: base)}',
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                ),
              ),
              if (over)
                const Text(
                  'Over budget',
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: AppColors.elevatedCard,
            color: accent,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  over
                      ? 'Over by ${AppFormatters.currency(remaining.abs(), currency: base)}'
                      : 'Remaining ${AppFormatters.currency(remaining, currency: base)}',
                  style: TextStyle(
                    color: over ? AppColors.error : AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).clamp(0, 999).toStringAsFixed(0)}%',
                style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (showOriginal) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Budget recorded as ${AppFormatters.currency(budget.amount, currency: budget.currency)}',
              style: const TextStyle(color: AppColors.faintText, fontSize: 11),
            ),
          ],
          if (budget.notes.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              budget.notes,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}
