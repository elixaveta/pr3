import 'package:flutter/material.dart';

void main() {
  runApp(const NotesApp());
}

/// Корневой виджет приложения.
class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Заметки',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const NotesPage(),
    );
  }
}

/// Модель одной заметки. isImportant — отметка «важная».
class Note {
  Note({required this.id, required this.text, this.isImportant = false});

  final int id;
  String text;
  bool isImportant;
}

/// Главный экран: поле ввода, кнопка «Сохранить» и список заметок с жестами.
class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final TextEditingController _controller = TextEditingController();
  final List<Note> _notes = [];
  int _nextId = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  /// Кнопка «Сохранить»: добавляет введённый текст в начало списка.
  void _addNote() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _showMessage('Введите текст заметки');
      return;
    }
    setState(() {
      _notes.insert(0, Note(id: _nextId++, text: text));
    });
    _controller.clear();
  }

  /// onTap: открыть заметку на отдельном экране (полный текст).
  void _openNote(Note note) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => NoteViewPage(note: note)));
  }

  /// onDoubleTap: отметить заметку как важную.
  void _markImportant(Note note) {
    if (note.isImportant) {
      _showMessage('Заметка уже отмечена как важная');
      return;
    }
    setState(() {
      note.isImportant = true;
    });
    _showMessage('Заметка отмечена как важная');
  }

  /// onLongPress: открыть диалог редактирования, после сохранения текст обновится.
  Future<void> _editNote(Note note) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => EditNoteDialog(initialText: note.text),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        note.text = result;
      });
      _showMessage('Заметка обновлена');
    }
  }

  /// Свайп вправо: вернуть обычный статус (убрать отметку «важная»).
  void _restoreNote(Note note) {
    if (note.isImportant) {
      setState(() {
        note.isImportant = false;
      });
      _showMessage('Заметка снова обычная');
    } else {
      _showMessage('Заметка и так обычная');
    }
  }

  /// Свайп влево: удалить заметку из списка.
  void _deleteNote(Note note) {
    setState(() {
      _notes.removeWhere((n) => n.id == note.id);
    });
    _showMessage('Заметка удалена');
  }

  /// Фон, который видно под карточкой во время свайпа.
  Widget _swipeBackground({
    required Color color,
    required IconData icon,
    required Alignment alignment,
  }) {
    return Container(
      color: color,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(icon, color: Colors.white),
    );
  }

  /// Карточка заметки с обработчиками жестов.
  Widget _buildNoteCard(Note note) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openNote(note),
      onDoubleTap: () => _markImportant(note),
      onLongPress: () => _editNote(note),
      child: Card(
        color: note.isImportant ? scheme.tertiaryContainer : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  note.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    color: note.isImportant ? scheme.onTertiaryContainer : null,
                  ),
                ),
              ),
              if (note.isImportant)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(Icons.star, color: Colors.amber),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Заметки')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Введите заметку',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addNote,
                  child: const Text('Сохранить'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              'Нажатие — открыть • двойное — важная • долгое — изменить • '
              'свайп влево — удалить • свайп вправо — снять «важная»',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: _notes.isEmpty
                ? const Center(child: Text('Заметок пока нет'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _notes.length,
                    itemBuilder: (context, index) {
                      final note = _notes[index];
                      return Dismissible(
                        key: ValueKey<int>(note.id),
                        direction: DismissDirection.horizontal,
                        // фон при свайпе вправо (восстановление)
                        background: _swipeBackground(
                          color: Colors.green,
                          icon: Icons.restore,
                          alignment: Alignment.centerLeft,
                        ),
                        // фон при свайпе влево (удаление)
                        secondaryBackground: _swipeBackground(
                          color: Colors.red,
                          icon: Icons.delete,
                          alignment: Alignment.centerRight,
                        ),
                        confirmDismiss: (direction) async {
                          if (direction == DismissDirection.startToEnd) {
                            // свайп вправо: заметку НЕ удаляем, только меняем статус
                            _restoreNote(note);
                            return false;
                          }
                          return true; // свайп влево: разрешаем удаление
                        },
                        onDismissed: (direction) => _deleteNote(note),
                        child: _buildNoteCard(note),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Экран просмотра: показывает полный текст заметки.
class NoteViewPage extends StatelessWidget {
  const NoteViewPage({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Заметка'),
        actions: [
          if (note.isImportant)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(Icons.star, color: Colors.amber),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Text(note.text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}

/// Диалог редактирования. Свой контроллер создаётся и удаляется
/// внутри State диалога, чтобы не было утечек и ошибок.
class EditNoteDialog extends StatefulWidget {
  const EditNoteDialog({super.key, required this.initialText});

  final String initialText;

  @override
  State<EditNoteDialog> createState() => _EditNoteDialogState();
}

class _EditNoteDialogState extends State<EditNoteDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() {
        _error = 'Заметка не может быть пустой';
      });
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Редактирование заметки'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: 6,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Сохранить')),
      ],
    );
  }
}
