import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_card.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _categories = ['Food', 'Shopping', 'Transportation', 'Rent', 'Utilities', 'Travel', 'Healthcare', 'Education', 'Other'];
  final _controller = TextEditingController();
  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton(backgroundColor: AppColors.primaryGold, foregroundColor: const Color(0xFF1A1405), onPressed: _add, child: const Icon(Icons.add)),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => MuallimCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), child: Row(children: [const Icon(Icons.folder_outlined, color: AppColors.primaryGold), const SizedBox(width: 12), Expanded(child: Text(_categories[i], style: const TextStyle(fontWeight: FontWeight.w600))), IconButton(onPressed: () => setState(() => _categories.removeAt(i)), icon: const Icon(Icons.delete_outline, color: AppColors.error))])),
      ),
    );
  }

  Future<void> _add() async {
    _controller.clear();
    await showDialog<void>(context: context, builder: (_) => AlertDialog(title: const Text('Add Category'), content: TextField(controller: _controller, decoration: const InputDecoration(labelText: 'Category name')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), TextButton(onPressed: () { if (_controller.text.trim().isNotEmpty) setState(() => _categories.add(_controller.text.trim())); Navigator.pop(context); }, child: const Text('Add', style: TextStyle(color: AppColors.primaryGold)))]));
  }
}

