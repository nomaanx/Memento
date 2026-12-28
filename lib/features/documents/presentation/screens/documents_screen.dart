import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/documents/domain/entities/app_document.dart';
import '../providers/document_provider.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  String _searchQuery = '';

  IconData _getFileIcon(String? type) {
    if (type == null) return Icons.insert_drive_file;
    final lower = type.toLowerCase();
    if (lower.contains('pdf')) return Icons.picture_as_pdf;
    if (lower.contains('doc') || lower.contains('docx') || lower.contains('txt')) return Icons.description;
    if (lower.contains('png') || lower.contains('jpg') || lower.contains('jpeg') || lower.contains('image')) return Icons.image;
    if (lower.contains('xls') || lower.contains('csv') || lower.contains('sheet')) return Icons.table_chart;
    if (lower.contains('zip') || lower.contains('rar')) return Icons.folder_zip;
    return Icons.insert_drive_file;
  }

  Color _getFileColor(String? type, ThemeData theme) {
    if (type == null) return theme.colorScheme.primary;
    final lower = type.toLowerCase();
    if (lower.contains('pdf')) return Colors.red;
    if (lower.contains('image')) return Colors.purple;
    if (lower.contains('sheet') || lower.contains('csv')) return Colors.green;
    return theme.colorScheme.primary;
  }

  Future<void> _pickAndSaveDocument() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.any,
      );

      if (file != null) {
        final userId = ref.read(authStateProvider.notifier).currentUser?.uid ?? 'anonymous';
        final fileSize = await file.length();
        final newDoc = AppDocument(
          id: const Uuid().v4(),
          name: file.name,
          path: file.path ?? 'web_file_${file.name}',
          fileType: file.extension ?? 'file',
          fileSize: fileSize,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          userId: userId,
        );

        await ref.read(documentsProvider.notifier).addDocument(newDoc);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Document "${file.name}" added successfully.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick document: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final docsState = ref.watch(documentsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents & Files'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(documentsProvider.notifier).loadDocuments(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _pickAndSaveDocument,
        icon: const Icon(Icons.attach_file),
        label: const Text('Attach File'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search documents...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: docsState.when(
              loading: () => const MementoLoadingState(),
              error: (e, _) => MementoErrorState(
                description: 'Failed to load documents: $e',
                onRetry: () => ref.read(documentsProvider.notifier).loadDocuments(),
              ),
              data: (docs) {
                final filtered = docs.where((d) {
                  if (_searchQuery.isEmpty) return true;
                  return d.name.toLowerCase().contains(_searchQuery) ||
                      (d.fileType?.toLowerCase().contains(_searchQuery) ?? false);
                }).toList();

                if (filtered.isEmpty) {
                  return MementoEmptyState(
                    title: _searchQuery.isEmpty ? 'No documents attached' : 'No matching documents',
                    description: _searchQuery.isEmpty
                        ? 'Attach important files, PDFs, or research notes to your workspace.'
                        : 'Try searching for a different keyword.',
                    icon: Icons.attach_file_outlined,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.m),
                  itemBuilder: (context, index) {
                    final doc = filtered[index];
                    return _buildDocCard(doc, theme);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocCard(AppDocument doc, ThemeData theme) {
    final icon = _getFileIcon(doc.fileType);
    final color = _getFileColor(doc.fileType, theme);

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.m),
      onTap: () => _showDocDetailsDialog(doc, theme),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.m),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.name,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      doc.formattedSize,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '•',
                      style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat.yMMMd().format(doc.createdAt),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.grey),
            onPressed: () => _deleteDocWithConfirm(doc),
          ),
        ],
      ),
    );
  }

  Future<void> _showDocDetailsDialog(AppDocument doc, ThemeData theme) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(doc.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('File Type:', doc.fileType?.toUpperCase() ?? 'UNKNOWN'),
            const SizedBox(height: 8),
            _buildDetailRow('File Size:', doc.formattedSize),
            const SizedBox(height: 8),
            _buildDetailRow('Added On:', DateFormat.yMMMd().add_jm().format(doc.createdAt)),
            const SizedBox(height: 8),
            _buildDetailRow('Local Path:', doc.path),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 2),
        SelectableText(value, style: const TextStyle(fontSize: 14)),
      ],
    );
  }

  Future<void> _deleteDocWithConfirm(AppDocument doc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text('Are you sure you want to remove "${doc.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(documentsProvider.notifier).deleteDocument(doc.id);
    }
  }
}
