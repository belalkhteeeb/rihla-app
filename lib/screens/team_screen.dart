import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';

/// المنافسات بين أعضاء الفريق.
/// نقاطك تُحسب تلقائيًا من جدول العبادات. كل عضو يرسل "كود التقدم" (واتساب مثلًا)
/// فيلصقه الآخرون لتتحدث لوحة الصدارة، بدون حاجة لخادم أو حساب.
class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final now = dateOnly(DateTime.now());
    final active = s.competitions.where((c) => !dateOnly(c.end).isBefore(now)).toList();
    final ended = s.competitions.where((c) => dateOnly(c.end).isBefore(now)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المنافسات')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: RihlaColors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.emoji_events),
        label: const Text('منافسة جديدة'),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _NewCompetition())),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          _SyncCard(),
          PillTitle(
            'أعضاء الفريق (${s.members.length})',
            trailing: IconButton.filledTonal(
              icon: const Icon(Icons.person_add_alt),
              onPressed: () async {
                final n = await promptText(context, title: 'إضافة عضو', hint: 'الاسم كما سيكتبه في التطبيق');
                if (n != null && n.trim().isNotEmpty) s.addMember(n);
              },
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in s.members)
                InputChip(
                  avatar: CircleAvatar(
                    backgroundColor: m.isMe ? RihlaColors.green : RihlaColors.soft,
                    child: Text(m.name.characters.first,
                        style: TextStyle(color: m.isMe ? Colors.white : RihlaColors.ink, fontSize: 12)),
                  ),
                  label: Text(m.isMe ? '${m.name} (أنا)' : m.name),
                  onDeleted: m.isMe
                      ? null
                      : () async {
                          if (await confirm(context, 'حذف ${m.name} من الفريق؟')) s.removeMember(m);
                        },
                  onPressed: m.isMe
                      ? () async {
                          final n = await promptText(context, title: 'اسمك', initial: s.userName);
                          if (n != null && n.trim().isNotEmpty) s.setUserName(n);
                        }
                      : null,
                ),
            ],
          ),
          const PillTitle('منافسات جارية'),
          if (active.isEmpty)
            const EmptyHint('أنشئ منافسة على قيام الليل أو ورد القرآن أو أي عادة مع فريقك',
                icon: Icons.emoji_events_outlined),
          for (final c in active) _CompetitionCard(competition: c),
          if (ended.isNotEmpty) ...[
            const PillTitle('منافسات منتهية'),
            for (final c in ended) _CompetitionCard(competition: c),
          ],
        ],
      ),
    );
  }
}

class _SyncCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Card(
      color: RihlaColors.soft,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('مشاركة التقدم مع الفريق', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            const Text(
              'انسخ كود تقدمك وأرسله لمجموعة الفريق، والصق أكواد زملائك هنا لتتحدث لوحة الصدارة.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.copy),
                    label: const Text('نسخ كودي'),
                    onPressed: () async {
                      final code = s.myProgressCode();
                      await Clipboard.setData(ClipboardData(
                        text: 'تقدمي في مفكرتي في الرحلة 🌱\nالصق هذا الكود في صفحة المنافسات:\n$code',
                      ));
                      if (context.mounted) toast(context, 'تم نسخ الكود، أرسله لفريقك');
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text('لصق كود عضو'),
                    onPressed: () async {
                      final clip = await Clipboard.getData(Clipboard.kTextPlain);
                      if (!context.mounted) return;
                      final code = await promptText(
                        context,
                        title: 'الصق كود التقدم',
                        initial: (clip?.text ?? '').contains('RIHLA:') ? clip!.text! : '',
                        maxLines: 4,
                      );
                      if (code == null || code.trim().isEmpty || !context.mounted) return;
                      try {
                        final name = s.importProgressCode(code);
                        toast(context, 'تم تحديث تقدم $name ✅');
                      } on FormatException catch (e) {
                        toast(context, e.message);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CompetitionCard extends StatelessWidget {
  final Competition competition;
  const _CompetitionCard({required this.competition});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = competition;
    final board = s.leaderboard(c);
    final top = board.isEmpty ? 0 : board.first.value;
    final now = dateOnly(DateTime.now());
    final left = dateOnly(c.end).difference(now).inDays;
    const medals = ['🥇', '🥈', '🥉'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(c.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'delete' && await confirm(context, 'حذف منافسة "${c.title}"؟')) {
                      s.deleteCompetition(c);
                    }
                  },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('حذف المنافسة'))],
                ),
              ],
            ),
            Text(
              '${formatShort(c.start)} ← ${formatShort(c.end)} · '
              '${left < 0 ? 'انتهت' : left == 0 ? 'آخر يوم!' : 'باقي $left يوم'}',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(c.habitNames.join(' · '), style: const TextStyle(color: RihlaColors.greenDark, fontSize: 12)),
            const Divider(),
            for (var i = 0; i < board.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(i < 3 && board[i].value > 0 ? medals[i] : '${i + 1}',
                          style: const TextStyle(fontSize: 18)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  board[i].key.isMe ? '${board[i].key.name} (أنا)' : board[i].key.name,
                                  style: TextStyle(
                                    fontWeight: board[i].key.isMe ? FontWeight.w800 : FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text('${board[i].value} نقطة', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 3),
                          ProgressBar(top == 0 ? 0 : board[i].value / top, height: 6),
                          if (!board[i].key.isMe)
                            Text(
                              board[i].key.lastSync == null
                                  ? 'لم يُرسل كوده بعد'
                                  : 'آخر تحديث: ${formatShort(board[i].key.lastSync!)}',
                              style: const TextStyle(fontSize: 11, color: Colors.black45),
                            ),
                        ],
                      ),
                    ),
                    PopupMenuButton<int>(
                      tooltip: 'نقاط إضافية',
                      icon: const Icon(Icons.more_vert, size: 18),
                      onSelected: (d) => s.addBonus(c, board[i].key, d),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 1, child: Text('+1 نقطة إضافية')),
                        PopupMenuItem(value: 5, child: Text('+5 نقاط إضافية')),
                        PopupMenuItem(value: -1, child: Text('−1 نقطة')),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NewCompetition extends StatefulWidget {
  const _NewCompetition();

  @override
  State<_NewCompetition> createState() => _NewCompetitionState();
}

class _NewCompetitionState extends State<_NewCompetition> {
  final _title = TextEditingController();
  final Set<String> _habits = {};
  DateTime _start = dateOnly(DateTime.now());
  DateTime _end = dateOnly(DateTime.now()).add(const Duration(days: 6));

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('منافسة جديدة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'اسم المنافسة', hintText: 'مثال: تحدي قيام الليل'),
          ),
          const SizedBox(height: 16),
          const Text('المدة', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final n in [7, 14, 30, 40])
                ActionChip(
                  label: Text('$n يوم'),
                  onPressed: () => setState(() => _end = _start.add(Duration(days: n - 1))),
                ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range),
            label: Text('من ${formatShort(_start)} إلى ${formatShort(_end)}'),
            onPressed: () async {
              final r = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
                initialDateRange: DateTimeRange(start: _start, end: _end),
              );
              if (r == null) return;
              setState(() {
                _start = dateOnly(r.start);
                _end = dateOnly(r.end);
              });
            },
          ),
          const SizedBox(height: 16),
          const Text('العبادات والعادات المحتسبة', style: TextStyle(fontWeight: FontWeight.w800)),
          const Text('النقاط حسب نقاط كل عبادة في جدولك', style: TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final h in s.activeHabits)
                FilterChip(
                  label: Text('${h.icon} ${h.name} (${h.points})'),
                  selected: _habits.contains(h.name),
                  selectedColor: RihlaColors.soft,
                  onSelected: (v) => setState(() => v ? _habits.add(h.name) : _habits.remove(h.name)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              if (_title.text.trim().isEmpty || _habits.isEmpty) {
                toast(context, 'اكتب اسم المنافسة واختر عبادة واحدة على الأقل');
                return;
              }
              s.addCompetition(Competition(
                id: newId(),
                title: _title.text.trim(),
                habitNames: _habits.toList(),
                start: _start,
                end: _end,
              ));
              Navigator.pop(context);
            },
            child: const Text('بدء المنافسة'),
          ),
          const SizedBox(height: 12),
          const Text(
            'تنبيه: أعضاء الفريق يجب أن يكتبوا أسماء العبادات بنفس الصيغة في تطبيقاتهم حتى تُحتسب نقاطهم.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
