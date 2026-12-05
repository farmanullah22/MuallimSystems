import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/mock/app_state.dart';
import '../../../../data/models/models.dart';
import '../../../../shared/widgets/muallim_card.dart';
import '../../../../shared/widgets/muallim_states.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});
  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  String _query = '';
  String _category = 'All';
  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(appStateProvider).documents.where((d) => (_category == 'All' || d.category == _category) && d.name.toLowerCase().contains(_query.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Documents'), actions: [IconButton(onPressed: _upload, icon: const Icon(Icons.upload_file_outlined))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(AppSpacing.screenPadding), child: Column(children: [
          TextField(decoration: const InputDecoration(hintText: 'Search documents', prefixIcon: Icon(Icons.search)), onChanged: (v)=>setState(()=>_query=v)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(initialValue: _category, decoration: const InputDecoration(labelText: 'Category'), items: const ['All','Employee Documents','Payroll Documents','Company Documents'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged: (v)=>setState(()=>_category=v??'All')),
        ])),
        Expanded(child: docs.isEmpty ? const MuallimEmptyState(icon: Icons.folder_open_outlined, title: 'No documents', message: 'Upload documents to keep records organized.') : ListView.separated(padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding,0,AppSpacing.screenPadding,24), itemCount: docs.length, separatorBuilder: (_, _)=>const SizedBox(height:10), itemBuilder: (_, i) {
          final d = docs[i];
          return MuallimCard(padding: const EdgeInsets.all(14), child: Row(children: [Icon(d.type == 'PDF' ? Icons.picture_as_pdf : Icons.insert_drive_file_outlined, color: AppColors.primaryGold), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.name, style: const TextStyle(fontWeight: FontWeight.w600)), Text('${d.category} • ${AppFormatters.date(d.date)} • ${d.size}', style: const TextStyle(color: AppColors.mutedText, fontSize: 12))])), IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Previewing ${d.name} (mock)'))), icon: const Icon(Icons.visibility_outlined)), IconButton(onPressed: () => ref.read(appStateProvider.notifier).deleteDocument(d.id), icon: const Icon(Icons.delete_outline, color: AppColors.error))]));
        })),
      ]),
    );
  }

  Future<void> _upload() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final f = result.files.first;
    ref.read(appStateProvider.notifier).addDocument(AppDocument(id: const Uuid().v4(), name: f.name, type: (f.extension ?? 'FILE').toUpperCase(), category: 'Company Documents', date: DateTime.now(), size: '${(f.size / 1024).toStringAsFixed(1)} KB'));
  }
}

