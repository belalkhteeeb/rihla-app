import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';

/// متابعة العبادات والعادات: جدول أسبوعي من السبت إلى الجمعة كما في المفكرة.
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  DateTime _week = weekStart(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final days = weekDays(_week);
    final habits = s.activeHabits;
    final today = dateOnly(DateTime.now());
    final best = habits.isEmpty
        ? null
        : (habits.map((h) => MapEntry(h, s.streak(h, today))).toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('متابعة العبادات والعادات'),
        actions: [
          IconButton(
            tooltip: 'إضافة عبادة أو عادة',
            icon: const Icon(Icons.add),
            onPressed: () => showHabitSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: RihlaColors.ink, borderRadius: BorderRadius.circular(16)),
            child: const Text(
              'لا أحد يمكنه إنقاذك، أنت قائد السفينة',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          PeriodNavigator(
            label: 'إنجاز الأسبوع ${(s.weekProgress(_week) * 100).round()}%',
            subLabel: formatWeek(_week),
            onPrev: () => setState(() => _week = _week.subtract(const Duration(days: 7))),
            onNext: () => setState(() => _week = _week.add(const Duration(days: 7))),
            onToday: () => setState(() => _week = weekStart(DateTime.now())),
          ),
          ProgressBar(s.weekProgress(_week), height: 10),
          if (best != null && best.value > 1)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text('🔥 أطول سلسلة حالية: ${best.key.name} (${best.value} يوم متتالي)',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 10),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _GridHeader(days: days, today: today),
                for (var i = 0; i < habits.length; i++)
                  _HabitRow(habit: habits[i], days: days, shaded: i.isOdd),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('اضغط مطولًا على اسم العبادة لتعديلها أو أرشفتها.',
              style: TextStyle(color: Colors.black45, fontSize: 12)),
        ],
      ),
    );
  }
}

const _nameWidth = 118.0;

class _GridHeader extends StatelessWidget {
  final List<DateTime> days;
  final DateTime today;
  const _GridHeader({required this.days, required this.today});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFE6E8E0),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const SizedBox(
            width: _nameWidth,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('العادات', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          for (final d in days)
            Expanded(
              child: Column(
                children: [
                  Text(
                    arabicWeekdays[d.weekday]!.replaceFirst('ال', ''),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: d.weekday == DateTime.friday ? RihlaColors.greenDark : Colors.black87,
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: sameDay(d, today) ? RihlaColors.green : null,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${d.day}',
                        style: TextStyle(
                          fontSize: 11,
                          color: sameDay(d, today) ? Colors.white : Colors.black54,
                        )),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  final Habit habit;
  final List<DateTime> days;
  final bool shaded;
  const _HabitRow({required this.habit, required this.days, required this.shaded});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final streak = s.streak(habit, DateTime.now());
    return Container(
      color: shaded ? const Color(0xFFF4F5F0) : Colors.white,
      child: Row(
        children: [
          SizedBox(
            width: _nameWidth,
            child: InkWell(
              onLongPress: () => showHabitSheet(context, existing: habit),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${habit.icon} ${habit.name}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    if (streak > 1)
                      Text('🔥 $streak', style: const TextStyle(fontSize: 11, color: Colors.deepOrange)),
                  ],
                ),
              ),
            ),
          ),
          for (final d in days)
            Expanded(
              child: habit.appliesOn(d)
                  ? InkWell(
                      onTap: () => s.toggleHabit(habit, d),
                      child: SizedBox(
                        height: 44,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: s.isChecked(habit, d) ? RihlaColors.green : Colors.white,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: s.isChecked(habit, d) ? RihlaColors.green : const Color(0xFFBFC3B5),
                                width: 1.5,
                              ),
                            ),
                            child: s.isChecked(habit, d)
                                ? const Icon(Icons.check, size: 16, color: Colors.white)
                                : null,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(
                      height: 44,
                      child: Center(child: Text('—', style: TextStyle(color: Colors.black26))),
                    ),
            ),
        ],
      ),
    );
  }
}

/// إضافة/تعديل عبادة أو عادة
Future<void> showHabitSheet(BuildContext context, {Habit? existing}) {
  final s = context.read<AppState>();
  final name = TextEditingController(text: existing?.name ?? '');
  final icon = TextEditingController(text: existing?.icon ?? '✅');
  var isWorship = existing?.isWorship ?? true;
  var points = existing?.points ?? 1;
  final weekdays = <int>{...?existing?.weekdays};

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(existing == null ? 'عبادة / عادة جديدة' : 'تعديل',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 70,
                    child: TextField(
                      controller: icon,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(labelText: 'رمز'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: name,
                      autofocus: existing == null,
                      decoration: const InputDecoration(labelText: 'الاسم'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('عبادة')),
                  ButtonSegment(value: false, label: Text('عادة')),
                ],
                selected: {isWorship},
                onSelectionChanged: (v) => setSheet(() => isWorship = v.first),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('النقاط في المنافسات:'),
                  const Spacer(),
                  IconButton(
                    onPressed: points > 1 ? () => setSheet(() => points--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$points', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    onPressed: () => setSheet(() => points++),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              const Text('أيام التطبيق (اتركها فارغة = كل الأيام):'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final w in weekOrder)
                    FilterChip(
                      label: Text(arabicWeekdays[w]!),
                      selected: weekdays.contains(w),
                      onSelected: (v) => setSheet(() => v ? weekdays.add(w) : weekdays.remove(w)),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  if (name.text.trim().isEmpty) return;
                  final ic = icon.text.trim().isEmpty ? '✅' : icon.text.trim();
                  if (existing == null) {
                    s.addHabit(Habit(
                      id: newId(),
                      name: name.text.trim(),
                      icon: ic,
                      isWorship: isWorship,
                      points: points,
                      weekdays: weekdays.toList(),
                    ));
                  } else {
                    existing
                      ..name = name.text.trim()
                      ..icon = ic
                      ..isWorship = isWorship
                      ..points = points
                      ..weekdays = weekdays.toList();
                    s.updateHabit();
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('حفظ'),
              ),
              if (existing != null)
                TextButton(
                  onPressed: () {
                    s.archiveHabit(existing);
                    Navigator.pop(ctx);
                  },
                  child: const Text('أرشفة (إخفاء من الجدول مع الاحتفاظ بالسجل)',
                      style: TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
