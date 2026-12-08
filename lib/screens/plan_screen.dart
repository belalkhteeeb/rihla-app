import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';

/// التخطيط: تقويم الشهر + أهداف الشهر حسب الجانب، وأهداف الأسبوع + صلة الرحم والتواصل.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('التخطيط'),
          bottom: const TabBar(
            indicatorColor: RihlaColors.green,
            labelColor: RihlaColors.ink,
            tabs: [Tab(text: 'الشهر'), Tab(text: 'الأسبوع')],
          ),
        ),
        body: const TabBarView(children: [_MonthTab(), _WeekTab()]),
      ),
    );
  }
}

class _MonthTab extends StatefulWidget {
  const _MonthTab();

  @override
  State<_MonthTab> createState() => _MonthTabState();
}

class _MonthTabState extends State<_MonthTab> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final period = monthKey(_month);
    final monthGoals = s.goalsFor('month', period);
    final done = monthGoals.where((g) => g.done).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        PeriodNavigator(
          label: 'شهر ${formatMonth(_month)}',
          subLabel: monthGoals.isEmpty ? null : 'أنجزت $done من ${monthGoals.length} هدف',
          onPrev: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
          onNext: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
          onToday: () => setState(() => _month = DateTime(DateTime.now().year, DateTime.now().month)),
        ),
        const PillTitle('تقويم الشهر'),
        _MonthCalendar(month: _month),
        const SizedBox(height: 6),
        const Wrap(spacing: 12, children: [
          _Legend(color: RihlaColors.soft, text: 'يوم كافي'),
          _Legend(color: Color(0xFFB9D77A), text: 'يوم مميز'),
          _Legend(color: RihlaColors.gold, text: 'يوم مثالي'),
        ]),
        PillTitle(
          'أهدافي خلال الشهر',
          trailing: TextButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('جانب'),
            onPressed: () async {
              final n = await promptText(context, title: 'جانب جديد', hint: 'مثال: الدعوي، التطوعي');
              if (n != null) s.addAspect(n);
            },
          ),
        ),
        for (final a in s.aspects)
          _AspectCard(
            aspect: a,
            goals: s.goalsFor('month', period, aspect: a),
            onAdd: () async {
              final t = await promptText(context, title: 'هدف في الجانب $a');
              if (t != null && t.trim().isNotEmpty) {
                s.addGoal(Goal(id: newId(), scope: 'month', period: period, title: t.trim(), aspect: a));
              }
            },
            onRemoveAspect: () async {
              if (await confirm(context, 'حذف الجانب "$a" من القائمة؟ (لن تُحذف أهدافه السابقة)')) {
                s.removeAspect(a);
              }
            },
          ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12)),
      ]);
}

Color _ratingColor(int r) => switch (r) {
      1 => RihlaColors.soft,
      2 => const Color(0xFFB9D77A),
      3 => RihlaColors.gold,
      _ => Colors.white,
    };

class _MonthCalendar extends StatelessWidget {
  final DateTime month;
  const _MonthCalendar({required this.month});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = (first.weekday - DateTime.saturday) % 7;
    final today = dateOnly(DateTime.now());

    return Column(
      children: [
        Row(
          children: [
            for (final w in weekOrder)
              Expanded(
                child: Center(
                  child: Text(
                    arabicWeekdays[w]!.replaceFirst('ال', ''),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: w == DateTime.friday ? RihlaColors.greenDark : Colors.black54,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: leading + daysInMonth,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemBuilder: (context, i) {
            if (i < leading) return const SizedBox();
            final d = DateTime(month.year, month.month, i - leading + 1);
            final rating = s.dayLog(d).rating;
            final tasks = s.tasksOn(d);
            final progress = s.dayProgress(d);
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _showDay(context, d),
              child: Container(
                decoration: BoxDecoration(
                  color: _ratingColor(rating),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: sameDay(d, today) ? RihlaColors.green : const Color(0xFFE3E6DA),
                    width: sameDay(d, today) ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${d.day}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    if (tasks.isNotEmpty || progress > 0)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (tasks.isNotEmpty)
                            const Icon(Icons.circle, size: 5, color: RihlaColors.ink),
                          if (progress > 0)
                            Icon(Icons.circle, size: 5, color: progress >= 0.8 ? RihlaColors.greenDark : RihlaColors.green),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  void _showDay(BuildContext context, DateTime d) {
    final s = context.read<AppState>();
    final log = s.dayLog(d);
    final tasks = s.tasksOn(d);
    final entries = s.journal.where((e) => sameDay(e.date, d)).toList();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formatDate(d), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text(formatHijri(d), style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 10),
            if (log.intention.isNotEmpty) Text('❝ ${log.intention}'),
            Text('التقييم: ${dayRatingIcons[log.rating]} ${dayRatings[log.rating]}'),
            Text('العبادات والعادات: ${(s.dayProgress(d) * 100).round()}%'),
            Text('المهام: ${tasks.where((t) => t.done).length} من ${tasks.length}'),
            for (final t in tasks) Text('  ${t.done ? '☑' : '☐'} ${t.title}'),
            if (entries.isNotEmpty) Text('اليوميات: ${entries.map((e) => e.title.isEmpty ? 'تدوينة' : e.title).join('، ')}'),
          ],
        ),
      ),
    );
  }
}

class _AspectCard extends StatelessWidget {
  final String aspect;
  final List<Goal> goals;
  final VoidCallback onAdd;
  final VoidCallback onRemoveAspect;
  const _AspectCard({
    required this.aspect,
    required this.goals,
    required this.onAdd,
    required this.onRemoveAspect,
  });

  @override
  Widget build(BuildContext context) {
    final done = goals.where((g) => g.done).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('الجانب $aspect', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(width: 8),
                if (goals.isNotEmpty)
                  Text('$done/${goals.length}', style: const TextStyle(color: RihlaColors.greenDark)),
                const Spacer(),
                IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: onAdd),
                PopupMenuButton<String>(
                  itemBuilder: (_) => const [PopupMenuItem(value: 'remove', child: Text('إزالة الجانب'))],
                  onSelected: (_) => onRemoveAspect(),
                ),
              ],
            ),
            if (goals.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('لا أهداف بعد', style: TextStyle(color: Colors.black38)),
              ),
            for (final g in goals) GoalTile(goal: g),
          ],
        ),
      ),
    );
  }
}

/// سطر هدف: مربع إنجاز + العنوان + ملاحظة (كما في صفحات الأهداف بالمفكرة)
class GoalTile extends StatelessWidget {
  final Goal goal;
  const GoalTile({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Checkbox(
        value: goal.done,
        activeColor: RihlaColors.green,
        onChanged: (_) => s.toggleGoal(goal),
      ),
      title: Text(
        goal.title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          decoration: goal.done ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: goal.note.isEmpty ? null : Text(goal.note),
      onTap: () async {
        final note = await promptText(context,
            title: 'ملاحظة / خطوات: ${goal.title}', initial: goal.note, maxLines: 3);
        if (note != null) {
          goal.note = note.trim();
          s.updateGoal();
        }
      },
      trailing: IconButton(
        icon: const Icon(Icons.close, size: 18),
        onPressed: () => s.deleteGoal(goal),
      ),
    );
  }
}

class _WeekTab extends StatefulWidget {
  const _WeekTab();

  @override
  State<_WeekTab> createState() => _WeekTabState();
}

class _WeekTabState extends State<_WeekTab> {
  DateTime _week = weekStart(DateTime.now());

  Future<void> _add(AppState s, String scope, String title, String period) async {
    final t = await promptText(context, title: title);
    if (t != null && t.trim().isNotEmpty) {
      s.addGoal(Goal(id: newId(), scope: scope, period: period, title: t.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final period = dayKey(_week);
    final weekGoals = s.goalsFor('week', period);
    final kin = s.goalsFor('kin', period);
    final lastWeekKin = s.goalsFor('kin', dayKey(_week.subtract(const Duration(days: 7))));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        PeriodNavigator(
          label: 'الأسبوع',
          subLabel: formatWeek(_week),
          onPrev: () => setState(() => _week = _week.subtract(const Duration(days: 7))),
          onNext: () => setState(() => _week = _week.add(const Duration(days: 7))),
          onToday: () => setState(() => _week = weekStart(DateTime.now())),
        ),
        PillTitle(
          'أهداف الأسبوع',
          trailing: IconButton.filledTonal(
            icon: const Icon(Icons.add),
            onPressed: () => _add(s, 'week', 'هدف لهذا الأسبوع', period),
          ),
        ),
        if (weekGoals.isNotEmpty) ProgressBar(weekGoals.where((g) => g.done).length / weekGoals.length),
        if (weekGoals.isEmpty) const EmptyHint('حدد أهم أهدافك لهذا الأسبوع'),
        if (weekGoals.isNotEmpty) Card(child: Column(children: [for (final g in weekGoals) GoalTile(goal: g)])),
        PillTitle(
          'صلة الرحم والتواصل',
          trailing: IconButton.filledTonal(
            icon: const Icon(Icons.add),
            onPressed: () => _add(s, 'kin', 'من ستصل هذا الأسبوع؟', period),
          ),
        ),
        if (kin.isEmpty && lastWeekKin.isNotEmpty)
          TextButton.icon(
            icon: const Icon(Icons.copy_all),
            label: const Text('نسخ قائمة الأسبوع الماضي'),
            onPressed: () {
              for (final g in lastWeekKin) {
                s.addGoal(Goal(id: newId(), scope: 'kin', period: period, title: g.title));
              }
            },
          ),
        if (kin.isEmpty) const EmptyHint('أضف أسماء من تريد التواصل معهم (زيارة، اتصال، رسالة)', icon: Icons.favorite_border),
        if (kin.isNotEmpty) Card(child: Column(children: [for (final g in kin) GoalTile(goal: g)])),
      ],
    );
  }
}
