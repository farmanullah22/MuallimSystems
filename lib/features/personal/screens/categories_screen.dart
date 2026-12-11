import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/muallim_card.dart';
import '../../../shared/widgets/muallim_states.dart';
import 'personal_finance_utils.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final query = _query.trim().toLowerCase();
    final categories = state.categories
        .where((category) => query.isEmpty || category.name.toLowerCase().contains(query))
        .toList()
      ..sort((a, b) {
        final byType = a.type.index.compareTo(b.type.index);
        return byType != 0 ? byType : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    final income = categories.where((c) => c.type == TransactionType.income).toList();
    final expense = categories.where((c) => c.type == TransactionType.expense).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryGold,
        foregroundColor: const Color(0xFF1A1405),
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.md,
            ),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search categories',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: categories.isEmpty
                ? MuallimEmptyState(
                    icon: Icons.category_outlined,
                    title: state.categories.isEmpty ? 'No categories yet' : 'No matches',
                    message: state.categories.isEmpty
                        ? 'Create income and expense categories to organise your transactions.'
                        : 'No category matches "$_query".',
                    actionLabel: state.categories.isEmpty ? 'Add category' : null,
                    onAction: state.categories.isEmpty ? () => _openEditor() : null,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      0,
                      AppSpacing.screenPadding,
                      AppSpacing.xxxl * 2,
                    ),
                    children: [
                      if (income.isNotEmpty) ...[
                        _SectionLabel(
                          label: 'Income categories',
                          count: income.length,
                          accent: AppColors.success,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...income.map((category) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CategoryCard(
                                category: category,
                                usage: categoryUsage(state, category),
                                onEdit: () => _openEditor(category: category),
                                onDelete: () => _delete(category),
                              ),
                            )),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (expense.isNotEmpty) ...[
                        _SectionLabel(
                          label: 'Expense categories',
                          count: expense.length,
                          accent: AppColors.error,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...expense.map((category) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CategoryCard(
                                category: category,
                                usage: categoryUsage(state, category),
                                onEdit: () => _openEditor(category: category),
                                onDelete: () => _delete(category),
                              ),
                            )),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditor({Category? category}) async {
    final nameController = TextEditingController(text: category?.name ?? '');
    var type = category?.type ?? TransactionType.expense;
    String? error;
    var busy = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> submit() async {
            final name = nameController.text.trim();
            if (name.isEmpty) {
              setDialogState(() => error = 'Category name is required.');
              return;
            }
            setDialogState(() {
              busy = true;
              error = null;
            });
            try {
              final notifier = ref.read(appStateProvider.notifier);
              if (category == null) {
                await notifier.addCategory(
                  Category(id: const Uuid().v4(), name: name, type: type),
                );
              } else {
                await notifier.updateCategory(category.copyWith(name: name, type: type));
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
                  error = 'Could not save the category: $exception';
                });
              }
            }
          }

          return AlertDialog(
            title: Text(category == null ? 'Add Category' : 'Edit Category'),
            content: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Category name'),
                    onSubmitted: busy ? null : (_) => submit(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<TransactionType>(
                    key: ValueKey('category-type-${type.name}'),
                    initialValue: type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: TransactionType.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(
                              value == TransactionType.income ? 'Income' : 'Expense',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: busy
                        ? null
                        : (value) => setDialogState(
                              () => type = value ?? TransactionType.expense,
                            ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 12.5, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: busy ? null : submit,
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(category == null ? 'Add' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
    nameController.dispose();
  }

  Future<void> _delete(Category category) async {
    final state = ref.read(appStateProvider);
    final messenger = ScaffoldMessenger.of(context);
    final used = categoryUsage(state, category);
    final replacements = state.categories
        .where((c) => c.id != category.id && c.type == category.type)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    if (used > 0 && replacements.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cannot delete category'),
          content: Text(
            '"${category.name}" is used by $used transaction(s). Add another '
            '${category.type == TransactionType.income ? 'income' : 'expense'} '
            'category first so those transactions can be reassigned.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    var replacementId = replacements.isEmpty ? null : replacements.first.id;
    String? error;
    var busy = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> submit() async {
            setDialogState(() {
              busy = true;
              error = null;
            });
            try {
              await ref.read(appStateProvider.notifier).deleteCategory(
                    category.id,
                    reassignToCategoryId: used > 0 ? replacementId : null,
                  );
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              if (mounted) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Deleted "${category.name}".')),
                );
              }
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
                  error = 'Could not delete the category: $exception';
                });
              }
            }
          }

          return AlertDialog(
            title: const Text('Delete Category'),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    used > 0
                        ? '"${category.name}" is used by $used transaction(s). Choose a '
                            'replacement ${category.type == TransactionType.income ? 'income' : 'expense'} '
                            'category before deleting.'
                        : 'Delete "${category.name}"? It is not used by any transaction.',
                  ),
                  if (used > 0) ...[
                    const SizedBox(height: AppSpacing.lg),
                    DropdownButtonFormField<String>(
                      key: ValueKey('replacement-$replacementId'),
                      initialValue: replacementId,
                      decoration: const InputDecoration(labelText: 'Reassign to'),
                      items: replacements
                          .map(
                            (replacement) => DropdownMenuItem(
                              value: replacement.id,
                              child: Text(replacement.name),
                            ),
                          )
                          .toList(),
                      onChanged: busy
                          ? null
                          : (value) => setDialogState(() => replacementId = value),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 12.5, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: busy || (used > 0 && replacementId == null) ? null : submit,
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Delete', style: TextStyle(color: AppColors.error)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.label,
    required this.count,
    required this.accent,
  });

  final String label;
  final int count;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.usage,
    required this.onEdit,
    required this.onDelete,
  });

  final Category category;
  final int usage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = category.type == TransactionType.income
        ? AppColors.success
        : AppColors.error;
    return MuallimCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              category.type == TransactionType.income
                  ? Icons.south_west_rounded
                  : Icons.north_east_rounded,
              color: accent,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  usage == 0
                      ? 'Not used yet'
                      : 'Used by $usage transaction${usage == 1 ? '' : 's'}',
                  style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
                ),
                if (category.isArchived) ...[
                  const SizedBox(height: 3),
                  const Text(
                    'Archived',
                    style: TextStyle(color: AppColors.warning, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit category',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 19),
          ),
          IconButton(
            tooltip: 'Delete category',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
