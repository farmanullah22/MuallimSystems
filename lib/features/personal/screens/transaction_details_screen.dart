import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../data/services/document_service.dart';
import '../../../data/services/financial_calculator.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_gold_button.dart';
import '../../../shared/widgets/muallim_states.dart';

class TransactionDetailsScreen extends ConsumerStatefulWidget {
  const TransactionDetailsScreen({
    super.key,
    required this.transactionId,
    this.scope = 'personal',
  });

  final String transactionId;

  /// The router currently only creates personal transaction details. The scope
  /// stays explicit so a company deep link can reuse this screen without
  /// inventing a new route.
  final String scope;

  @override
  ConsumerState<TransactionDetailsScreen> createState() => _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState extends ConsumerState<TransactionDetailsScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);

    final personal = state.personalTransactions
        .where((tx) => tx.id == widget.transactionId)
        .firstOrNull;
    final company = state.companyTransactions
        .where((tx) => tx.id == widget.transactionId)
        .firstOrNull;

    var isCompany = widget.scope == 'company';
    MoneyTransaction? transaction = isCompany ? company : personal;
    if (transaction == null) {
      final fallback = isCompany ? personal : company;
      if (fallback != null) {
        transaction = fallback;
        isCompany = !isCompany;
      }
    }

    if (transaction == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transaction Details')),
        body: MuallimEmptyState(
          icon: Icons.search_off,
          title: 'Transaction not found',
          message: 'This transaction may have been deleted or archived.',
          actionLabel: 'Go back',
          onAction: () => context.pop(),
        ),
      );
    }

    final tx = transaction;
    final isIncome = tx.type == TransactionType.income;
    final accent = isIncome ? AppColors.success : AppColors.error;
    final base = state.settings.baseCurrency;
    final document = tx.attachmentDocumentId == null
        ? null
        : state.documents.where((d) => d.id == tx.attachmentDocumentId).firstOrNull;
    final baseAmount = FinancialCalculator.transaction(state, tx);

    return Scaffold(
      appBar: AppBar(
        title: Text(isCompany ? 'Company Transaction' : 'Transaction Details'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            MuallimCard(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                children: [
                  Icon(
                    isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
                    color: accent,
                    size: 34,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '${isIncome ? '+' : '−'}${AppFormatters.currency(tx.amount, currency: tx.currency)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tx.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (tx.currency != base || tx.baseCurrency != base) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Recorded as ${AppFormatters.currency(tx.baseAmount, currency: tx.baseCurrency)} '
                      '· ${AppFormatters.currency(baseAmount, currency: base)} current',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Chip(label: isIncome ? 'Income' : 'Expense', accent: accent),
                      _Chip(label: tx.category, accent: AppColors.primaryGold),
                      if (isCompany) const _Chip(label: 'Company', accent: AppColors.info),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            MuallimCard(
              child: Column(
                children: [
                  _row('Type', isIncome ? 'Income' : 'Expense'),
                  _row('Category', tx.category),
                  _row('Date', AppFormatters.date(tx.date)),
                  _row('Payment method', tx.paymentMethod),
                  _row('Original currency', tx.currency),
                  _row('Original amount', AppFormatters.currency(tx.amount, currency: tx.currency)),
                  _row('Exchange rate', '1 ${tx.currency} = ${tx.exchangeRate} ${tx.baseCurrency}'),
                  _row('Base currency', tx.baseCurrency),
                  _row('Base amount', AppFormatters.currency(tx.baseAmount, currency: tx.baseCurrency)),
                  _row('Current base value', AppFormatters.currency(baseAmount, currency: base)),
                  _row('Description', tx.description.isEmpty ? '—' : tx.description),
                  _row('Created', _dateTime(tx.createdAt)),
                  _row('Updated', _dateTime(tx.updatedAt)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            MuallimCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      document?.isPdf == true
                          ? Icons.picture_as_pdf_outlined
                          : Icons.receipt_long_outlined,
                      color: AppColors.primaryGold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Attachment',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tx.attachment ?? 'No attachment',
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5),
                        ),
                        if (document != null && document.hasBytes) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${document.type} · ${document.size}',
                            style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : () => DocumentService.preview(context, document),
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            label: const Text('Preview attachment'),
                          ),
                        ] else if (tx.attachment != null) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'The linked file is not available in this workspace.',
                            style: TextStyle(color: AppColors.warning, fontSize: 11.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (!isCompany)
              MuallimGoldButton(
                label: 'Edit Transaction',
                icon: Icons.edit_outlined,
                onPressed: _busy
                    ? null
                    : () async {
                        await context.push(
                          '${AppRoutes.personal}/add?type=${isIncome ? 'income' : 'expense'}&id=${tx.id}',
                        );
                      },
              )
            else
              const Text(
                'Company transactions are managed from System → Company expenses.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mutedText, fontSize: 12.5),
              ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _busy ? null : () => _delete(tx, isCompany),
              icon: const Icon(Icons.delete_outline),
              label: Text(_busy ? 'Deleting…' : 'Delete Transaction'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(MoneyTransaction tx, bool isCompany) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text(
          'Delete "${tx.title}"? The record is archived so it no longer appears '
          'in reports, and it can be recovered from a backup.',
        ),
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

    setState(() => _busy = true);
    try {
      final notifier = ref.read(appStateProvider.notifier);
      if (isCompany) {
        await notifier.deleteCompanyTransaction(tx.id);
      } else {
        await notifier.deletePersonalTransaction(tx.id);
      }
      if (!mounted) return;
      context.pop();
    } on AppDataException catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        await _showError(error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        await _showError('Could not delete the transaction: $error');
      }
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

  static String _dateTime(DateTime date) =>
      '${AppFormatters.date(date)} · ${AppFormatters.time(date)}';

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Text(
        label,
        style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
