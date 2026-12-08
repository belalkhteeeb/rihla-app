import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import 'journal_screen.dart';

/// صفحة اليوم: النية، المهام بأوقاتها، العبادات، تقييم اليوم، والذكريات.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _day = dateOnly(DateTime.now());
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final s = context.read<AppState>();
      if (s.userName.isNotEmpty) return;
      final name = await promptText(context,
          title: 'أهلًا بك في رحلتك 🌱', hint: 'اكتب اسمك (يظهر لفريقك في المنافسات)');
      if (name != null && name.trim().isNotEmpty) s.setUserName(name);
    });
  }

  void _shift(int days) => setState(() => _day = DateTime(_day.year, _day.month, _day.day + days));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final isToday = sameDay(_day, DateTime.now());
    final log = s.dayLog(_day);
    final tasks = s.tasksOn(_day);
    final memories = isToday ? s.memoriesFor(_day) : <Memory>[];
    final doneTasks = tasks.where((t) => t.done).length;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            _Header(name: s.userName),
            PeriodNavigator(
              label: isToday ? 'اليوم · ${formatDate(_day)}' : formatDate(_day),
              subLabel: formatHijri(_day),
              onPrev: () => _shift(-1),
              onNext: () => _shift(1),
              onToday: () => setState(() => _day = dateOnly(DateTime.now())),
            ),
            _IntentionCard(
              text: log.intention,
              onEdit: () async {
                final t = await promptText(context,
                    title: 'اقتباس / تذكير مهم / تجديد نية', initial: log.intention, maxLines: 3);
                if (t != null) s.setIntention(_day, t);
              },
            ),
            for (final m in memories) _MemoryCard(memory: m),
            PillTitle(
              'مهام اليوم  ($doneTasks/${tasks.length})',
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (tasks.any((t) => !t.done))
                  IconButton(
                    tooltip: 'ترحيل غير المنجز لليوم التالي',
                    icon: const Icon(Icons.redo),
                    onPressed: () {
                      final n = s.carryOver(_day);
                      toast(context, 'تم ترحيل $n مهمة لليوم التالي');
                    },
                  ),
                IconButton.filledTonal(
                  icon: const Icon(Icons.add),
                  onPressed: () => showTaskSheet(context, _day),
                ),
              ]),
            ),
            if (tasks.isNotEmpty) _TasksProgress(tasks: tasks),
            if (tasks.isEmpty) const EmptyHint('لا مهام بعد. أضف مهامك مع وقت البداية والنهاية.'),
            for (final t in tasks) _TaskTile(task: t),
            const PillTitle('تقييم اليوم'),
            _RatingRow(
              rating: log.rating,
              onChanged: (r) => s.setRating(_day, r == log.rating ? 0 : r),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_note),
              label: const Text('دوّن يومياتك عن هذا اليوم'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => JournalEditor(
                    entry: JournalEntry(id: newId(), date: _day.add(Duration(hours: DateTime.now().hour))),
                    isNew: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  const _Header({required this.name});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'صباح الخير';
    if (h < 17) return 'طاب يومك';
    return 'مساء الخير';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset('assets/logo.png', width: 52, height: 52),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_greeting()}${name.isEmpty ? '' : ' يا $name'}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const Text('مفكرتي في الرحلة', style: TextStyle(color: RihlaColors.greenDark)),
            ],
          ),
        ),
      ],
    );
  }
}

class _IntentionCard extends StatelessWidget {
  final String text;
  final VoidCallback onEdit;
  const _IntentionCard({required this.text, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: RihlaColors.soft,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text('❝', style: TextStyle(fontSize: 30, color: RihlaColors.green)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text.isEmpty ? 'اكتب نيتك أو تذكيرًا مهمًا لهذا اليوم…' : text,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: text.isEmpty ? FontWeight.normal : FontWeight.w700,
                    color: text.isEmpty ? Colors.black45 : RihlaColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoryCard extends StatelessWidget {
  final Memory memory;
  const _MemoryCard({required this.memory});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF7E0),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: memory.entry == null
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => JournalEditor(entry: memory.entry!)),
                ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('📸 ${memory.label}',
                  style: const TextStyle(color: Color(0xFF9A7300), fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(memory.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              if (memory.body.isNotEmpty) Text(memory.body, maxLines: 3, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final Task task;
  const _TaskTile({required this.task});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final time = [task.from, task.to].whereType<String>().join(' ← ');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showTaskSheet(context, parseDayKey(task.date), existing: task),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
          child: Row(
            children: [
              Checkbox(
                value: task.done,
                activeColor: RihlaColors.green,
                onChanged: (_) => s.toggleTask(task),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        decoration: task.done ? TextDecoration.lineThrough : null,
                        color: task.done ? Colors.black38 : null,
                      ),
                    ),
                    if (time.isNotEmpty)
                      Text('🕒 $time', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    if (task.note.isNotEmpty)
                      Text(task.note, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(child: ProgressBar(task.progress / 100, height: 6)),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 38,
                          child: Text('${task.progress}%',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => s.deleteTask(task),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط تقدم مجمّع لمهام اليوم
class _TasksProgress extends StatelessWidget {
  final List<Task> tasks;
  const _TasksProgress({required this.tasks});

  @override
  Widget build(BuildContext context) {
    final p = tasksProgress(tasks);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          const Text('إنجاز اليوم', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(child: ProgressBar(p, height: 10)),
          const SizedBox(width: 8),
          Text('${(p * 100).round()}%',
              style: const TextStyle(fontWeight: FontWeight.w800, color: RihlaColors.greenDark)),
        ],
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  final int rating;
  final ValueChanged<int> onChanged;
  const _RatingRow({required this.rating, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var r = 1; r <= 3; r++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: SizedBox(
                  width: double.infinity,
                  child: Text('${dayRatingIcons[r]} ${dayRatings[r]}', textAlign: TextAlign.center),
                ),
                selected: rating == r,
                selectedColor: r == 3 ? RihlaColors.gold : RihlaColors.soft,
                showCheckmark: false,
                onSelected: (_) => onChanged(r),
              ),
            ),
          ),
      ],
    );
  }
}

String _fmtTime(TimeOfDay t) => '${two(t.hour)}:${two(t.minute)}';

TimeOfDay? _parseTime(String? s) {
  if (s == null) return null;
  final p = s.split(':');
  return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
}

/// نافذة إضافة/تعديل مهمة (العنوان، ملاحظة، من، إلى)
Future<void> showTaskSheet(BuildContext context, DateTime day, {Task? existing}) {
  final s = context.read<AppState>();
  final title = TextEditingController(text: existing?.title ?? '');
  final note = TextEditingController(text: existing?.note ?? '');
  String? from = existing?.from;
  String? to = existing?.to;
  var progress = (existing?.progress ?? 0).toDouble();

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        Future<void> pick(bool isFrom) async {
          final t = await showTimePicker(
            context: ctx,
            initialTime: _parseTime(isFrom ? from : to) ?? TimeOfDay.now(),
          );
          if (t == null) return;
          setSheet(() {
            if (isFrom) {
              from = _fmtTime(t);
            } else {
              to = _fmtTime(t);
            }
          });
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'مهمة جديدة · ${formatShort(day)}' : 'تعديل المهمة',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  autofocus: existing == null,
                  decoration: const InputDecoration(labelText: 'المهمة'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: note,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'تفاصيل (اختياري)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.schedule),
                        label: Text(from == null ? 'من' : 'من $from'),
                        onPressed: () => pick(true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.schedule),
                        label: Text(to == null ? 'إلى' : 'إلى $to'),
                        onPressed: () => pick(false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('نسبة الإنجاز', style: TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${progress.round()}%',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800, color: RihlaColors.greenDark)),
                  ],
                ),
                Slider(
                  value: progress,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  activeColor: RihlaColors.green,
                  label: '${progress.round()}%',
                  onChanged: (v) => setSheet(() => progress = v),
                ),
                Wrap(
                  spacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final v in [0, 25, 50, 75, 100])
                      ChoiceChip(
                        label: Text('$v%'),
                        selected: progress.round() == v,
                        showCheckmark: false,
                        onSelected: (_) => setSheet(() => progress = v.toDouble()),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () {
                    if (title.text.trim().isEmpty) return;
                    if (existing == null) {
                      s.addTask(Task(
                        id: newId(),
                        date: dayKey(day),
                        title: title.text.trim(),
                        note: note.text.trim(),
                        from: from,
                        to: to,
                        progress: progress.round(),
                      ));
                    } else {
                      existing
                        ..title = title.text.trim()
                        ..note = note.text.trim()
                        ..from = from
                        ..to = to;
                      s.setTaskProgress(existing, progress.round());
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Text('حفظ'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
