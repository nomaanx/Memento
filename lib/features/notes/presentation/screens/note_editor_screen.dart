import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:memento/features/notes/domain/entities/note.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:uuid/uuid.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  final Note? note;
  final String? noteId;

  const NoteEditorScreen({super.key, this.note, this.noteId});

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late TextEditingController _categoryController;
  late TextEditingController _tagsController;
  
  Note? _currentNote;
  bool _pinned = false;
  String? _projectId;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _currentNote = widget.note;
    _titleController = TextEditingController();
    _contentController = TextEditingController();
    _categoryController = TextEditingController();
    _tagsController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      if (_currentNote == null && widget.noteId != null) {
        final notes = ref.read(notesProvider).value;
        if (notes != null) {
          _currentNote = notes.where((n) => n.id == widget.noteId).firstOrNull;
        }
      }
      if (_currentNote != null) {
        _titleController.text = _currentNote!.title;
        _contentController.text = _currentNote!.content;
        _categoryController.text = _currentNote!.category ?? '';
        _tagsController.text = _currentNote!.tags ?? '';
        _pinned = _currentNote!.pinned;
        _projectId = _currentNote!.projectId;
      }
      _isInitialized = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _categoryController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _saveNote() {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authStateProvider.notifier).currentUser;
    if (user == null) return;

    final category = _categoryController.text.trim().isEmpty ? null : _categoryController.text.trim();
    final tags = _tagsController.text.trim().isEmpty ? null : _tagsController.text.trim();

    if (_currentNote == null) {
      // Create
      final newNote = Note(
        id: const Uuid().v4(),
        projectId: _projectId,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        category: category,
        tags: tags,
        pinned: _pinned,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: user.uid,
      );
      ref.read(notesProvider.notifier).addNote(newNote);
    } else {
      // Update
      final updatedNote = _currentNote!.copyWith(
        projectId: _projectId,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        category: category,
        tags: tags,
        pinned: _pinned,
        updatedAt: DateTime.now(),
      );
      ref.read(notesProvider.notifier).updateNote(updatedNote);
    }

    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _currentNote != null;
    final theme = Theme.of(context);
    final projectsState = ref.watch(projectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Note' : 'New Note'),
        actions: [
          IconButton(
            icon: Icon(_pinned ? Icons.push_pin : Icons.push_pin_outlined),
            color: _pinned ? theme.colorScheme.primary : null,
            tooltip: _pinned ? 'Unpin' : 'Pin',
            onPressed: () {
              setState(() {
                _pinned = !_pinned;
              });
            },
          ),
          TextButton(
            onPressed: _saveNote,
            child: const Text('Save'),
          ),
          const SizedBox(width: AppSpacing.s),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, 0),
                          child: TextFormField(
                            controller: _titleController,
                            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                            maxLines: null,
                            decoration: const InputDecoration(
                              hintText: 'Note Title',
                              border: InputBorder.none,
                            ),
                            validator: (value) => value == null || value.trim().isEmpty ? 'Title is required' : null,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                          child: Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String?>(
                                  isExpanded: true,
                                  initialValue: _projectId,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: AppSpacing.xs),
                                    border: InputBorder.none,
                                    prefixIcon: Icon(Icons.folder_outlined, size: 18),
                                    hintText: 'Workspace',
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('No Workspace', overflow: TextOverflow.ellipsis),
                                    ),
                                    if (projectsState.hasValue)
                                      ...projectsState.value!.map(
                                        (p) => DropdownMenuItem<String?>(
                                          value: p.id,
                                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                                        ),
                                      ),
                                  ],
                                  onChanged: (val) => setState(() => _projectId = val),
                                ),
                              ),
                  const SizedBox(width: AppSpacing.m),
                  Expanded(
                    child: TextFormField(
                      controller: _categoryController,
                      style: theme.textTheme.bodyMedium,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: AppSpacing.xs),
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.category_outlined, size: 18),
                        hintText: 'Category',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
              child: TextFormField(
                controller: _tagsController,
                style: theme.textTheme.bodyMedium,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: AppSpacing.xs),
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.tag, size: 18),
                  hintText: 'Tags (e.g. ideas, draft, flutter)',
                ),
              ),
            ),
            const Divider(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                child: TextFormField(
                  controller: _contentController,
                  style: theme.textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    hintText: 'Start writing... (Markdown supported)',
                    border: InputBorder.none,
                  ),
                  minLines: 8,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                ),
              ),
            ),
          ],
        ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
