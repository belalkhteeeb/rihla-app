import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';

/// اليوميات: تدوين، بحث، مفضلة، وذكريات "في مثل هذا اليوم".
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  String _query = '';
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = _query.trim();
    final entries = s.journalSorted.where((e) {
      if (_favoritesOnly && !e.favorite) return false;
      if (q.isEmpty) return true;
      return e.title.contains(q) || e.body.contains(q) || e.tags.any((t) => t.contains(q));
    }).toList();
    final memories = s.memoriesFor(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('اليوميات'),
        actions: [
          IconButton(
            tooltip: 'المفضلة',
            icon: Icon(_favoritesOnly ? Icons.favorite : Icons.favorite_border, color: Colors.redAccent),
            onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: RihlaColors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit),
        label: const Text('تدوينة جديدة'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => JournalEditor(entry: JournalEntry(id: newId(), date: DateTime.now()), isNew: true),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'ابحث في يومياتك أو الوسوم…',
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          if (memories.isNotEmpty && q.isEmpty && !_favoritesOnly) ...[
            const PillTitle('ذكرياتك اليوم 📸'),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: memories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final m = memories[i];
                  return SizedBox(
                    width: 240,
                    child: Card(
                      color: const Color(0xFFFFF7E0),
                      child: InkWell(
                        onTap: m.entry == null
                            ? null
                            : () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => JournalEditor(entry: m.entry!))),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.label,
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF9A7300))),
                              Text(m.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              Expanded(
                                child: Text(m.body, overflow: TextOverflow.fade),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const PillTitle('كل التدوينات'),
          if (entries.isEmpty)
            const EmptyHint('ابدأ بتدوين أول يوم في رحلتك ✍️', icon: Icons.auto_stories_outlined),
          for (final e in entries) _EntryCard(entry: e),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final JournalEntry entry;
  const _EntryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JournalEditor(entry: entry))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (entry.mood >= 0) Text(moods[entry.mood], style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.title.isEmpty ? 'بدون عنوان' : entry.title,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text('${formatDate(entry.date)} · ${formatHijri(entry.date)}',
                            style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(entry.favorite ? Icons.favorite : Icons.favorite_border, color: Colors.redAccent),
                    onPressed: () => s.toggleFavorite(entry),
                  ),
                ],
              ),
              if (entry.body.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(entry.body, maxLines: 3, overflow: TextOverflow.ellipsis),
              ],
              if (entry.tags.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final t in entry.tags)
                      Text('#$t', style: const TextStyle(color: RihlaColors.greenDark, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class JournalEditor extends StatefulWidget {
  final JournalEntry entry;
  final bool isNew;
  const JournalEditor({super.key, required this.entry, this.isNew = false});

  @override
  State<JournalEditor> createState() => _JournalEditorState();
}

class _JournalEditorState extends State<JournalEditor> {
  late final _title = TextEditingController(text: widget.entry.title);
  late final _body = TextEditingController(text: widget.entry.body);
  late final _tags = TextEditingController(text: widget.entry.tags.join('، '));
  late int _mood = widget.entry.mood;
  late DateTime _date = widget.entry.date;

  void _save() {
    final s = context.read<AppState>();
    if (_title.text.trim().isEmpty && _body.text.trim().isEmpty) {
      Navigator.pop(context);
      return;
    }
    widget.entry
      ..title = _title.text.trim()
      ..body = _body.text.trim()
      ..mood = _mood
      ..date = _date
      ..tags = _tags.text
          .split(RegExp(r'[،,#\s]+'))
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toSet()
          .toList();
    s.saveEntry(widget.entry);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'تدوينة جديدة' : 'تدوينة'),
        actions: [
          if (!widget.isNew)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirm(context, 'حذف هذه التدوينة نهائيًا؟')) {
                  if (!context.mounted) return;
                  context.read<AppState>().deleteEntry(widget.entry);
                  Navigator.pop(context);
                }
              },
            ),
          TextButton(onPressed: _save, child: const Text('حفظ')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ActionChip(
            avatar: const Icon(Icons.calendar_today, size: 16),
            label: Text('${formatDate(_date)} · ${formatHijri(_date)}'),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
            },
          ),
          const SizedBox(height: 12),
          const Text('كيف كان شعورك؟', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (var i = 0; i < moods.length; i++)
                ChoiceChip(
                  label: Text(moods[i], style: const TextStyle(fontSize: 22)),
                  selected: _mood == i,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _mood = _mood == i ? -1 : i),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(hintText: 'عنوان اليوم'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _body,
            minLines: 10,
            maxLines: null,
            decoration: const InputDecoration(
              hintText: 'ماذا حدث اليوم؟ ما الذي تعلمته؟ على ماذا تحمد الله؟',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _tags,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.tag),
              hintText: 'وسوم مفصولة بفاصلة: سفر، عائلة، إنجاز',
            ),
          ),
        ],
      ),
    );
  }
}
