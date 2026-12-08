import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'utils/dates.dart';

/// ذكرى تظهر في الصفحة الرئيسية
class Memory {
  final String label;
  final String title;
  final String body;
  final DateTime date;
  final JournalEntry? entry;

  Memory({
    required this.label,
    required this.title,
    required this.body,
    required this.date,
    this.entry,
  });
}

const defaultAspects = ['الديني', 'الصحي', 'الأسري والاجتماعي', 'العلمي', 'المهني', 'المالي'];

List<Habit> defaultHabits() => [
      Habit(id: newId(), name: 'سنة الفجر', icon: '🌅'),
      Habit(id: newId(), name: 'صلاة الفجر', icon: '🕌', points: 2),
      Habit(id: newId(), name: 'أذكار الصباح', icon: '📿'),
      Habit(id: newId(), name: 'صلاة الضحى', icon: '☀️'),
      Habit(id: newId(), name: 'صلاة الظهر', icon: '🕌', points: 2),
      Habit(id: newId(), name: 'صلاة العصر', icon: '🕌', points: 2),
      Habit(id: newId(), name: 'صلاة المغرب', icon: '🕌', points: 2),
      Habit(id: newId(), name: 'صلاة العشاء', icon: '🕌', points: 2),
      Habit(id: newId(), name: 'أذكار المساء', icon: '📿'),
      Habit(id: newId(), name: 'ورد القرآن', icon: '📖', points: 2),
      Habit(id: newId(), name: 'الوتر', icon: '🌙'),
      Habit(id: newId(), name: 'خبيئة اليوم', icon: '🤍'),
      Habit(id: newId(), name: 'قيام الليل', icon: '✨', points: 3),
      Habit(id: newId(), name: 'صيام الاثنين والخميس', icon: '🍃', points: 3, weekdays: [1, 4]),
      Habit(id: newId(), name: 'رياضة', icon: '🏃', isWorship: false),
      Habit(id: newId(), name: 'قراءة', icon: '📚', isWorship: false),
    ];

class AppState extends ChangeNotifier {
  static const _storageKey = 'rihla_data_v1';
  SharedPreferences? _prefs;
  bool loaded = false;

  String userName = '';
  List<String> aspects = List.of(defaultAspects);
  List<Task> tasks = [];
  List<Habit> habits = [];
  Map<String, Set<String>> checks = {}; // yyyy-MM-dd -> habit ids
  Map<String, DayLog> days = {};
  List<Goal> goals = [];
  List<JournalEntry> journal = [];
  List<Member> members = [];
  List<Competition> competitions = [];

  // ---------------- التخزين ----------------

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw == null) {
      habits = defaultHabits();
    } else {
      try {
        _fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('تعذر قراءة البيانات: $e');
        habits = defaultHabits();
      }
    }
    _ensureMe();
    loaded = true;
    notifyListeners();
  }

  void _save() {
    _prefs?.setString(_storageKey, jsonEncode(_toJson()));
    notifyListeners();
  }

  Map<String, dynamic> _toJson() => {
        'userName': userName,
        'aspects': aspects,
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'habits': habits.map((e) => e.toJson()).toList(),
        'checks': checks.map((k, v) => MapEntry(k, v.toList())),
        'days': days.map((k, v) => MapEntry(k, v.toJson())),
        'goals': goals.map((e) => e.toJson()).toList(),
        'journal': journal.map((e) => e.toJson()).toList(),
        'members': members.map((e) => e.toJson()).toList(),
        'competitions': competitions.map((e) => e.toJson()).toList(),
      };

  List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
      (v as List? ?? []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();

  void _fromJson(Map<String, dynamic> j) {
    userName = j['userName'] ?? '';
    aspects = List<String>.from(j['aspects'] as List? ?? defaultAspects);
    tasks = _list(j['tasks'], Task.fromJson);
    habits = _list(j['habits'], Habit.fromJson);
    checks = (j['checks'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, (v as List).cast<String>().toSet()),
    );
    days = (j['days'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, DayLog.fromJson(Map<String, dynamic>.from(v as Map))),
    );
    goals = _list(j['goals'], Goal.fromJson);
    journal = _list(j['journal'], JournalEntry.fromJson);
    members = _list(j['members'], Member.fromJson);
    competitions = _list(j['competitions'], Competition.fromJson);
  }

  void _ensureMe() {
    if (!members.any((m) => m.isMe)) {
      members.insert(0, Member(id: newId(), name: userName.isEmpty ? 'أنا' : userName, isMe: true));
    }
  }

  Member get me => members.firstWhere((m) => m.isMe);

  void setUserName(String name) {
    userName = name.trim();
    me.name = userName.isEmpty ? 'أنا' : userName;
    _save();
  }

  // ---------------- المهام ----------------

  List<Task> tasksOn(DateTime d) {
    final k = dayKey(d);
    final list = tasks.where((t) => t.date == k).toList();
    list.sort((a, b) => (a.from ?? '99').compareTo(b.from ?? '99'));
    return list;
  }

  void addTask(Task t) {
    tasks.add(t);
    _save();
  }

  void updateTask() => _save();

  void toggleTask(Task t) {
    t.progress = t.done ? 0 : 100;
    _save();
  }

  void setTaskProgress(Task t, int progress) {
    t.progress = progress.clamp(0, 100);
    _save();
  }

  void deleteTask(Task t) {
    tasks.remove(t);
    _save();
  }

  /// نقل المهام غير المنجزة من يوم إلى اليوم التالي
  int carryOver(DateTime from) {
    final next = DateTime(from.year, from.month, from.day + 1);
    var n = 0;
    for (final t in tasksOn(from).where((t) => !t.done)) {
      t.date = dayKey(next);
      n++;
    }
    if (n > 0) _save();
    return n;
  }

  // ---------------- اليوم ----------------

  DayLog dayLog(DateTime d) => days[dayKey(d)] ?? DayLog();

  void setIntention(DateTime d, String text) {
    final log = days.putIfAbsent(dayKey(d), () => DayLog());
    log.intention = text;
    _save();
  }

  void setRating(DateTime d, int rating) {
    final log = days.putIfAbsent(dayKey(d), () => DayLog());
    log.rating = rating;
    _save();
  }

  // ---------------- العبادات والعادات ----------------

  List<Habit> get activeHabits => habits.where((h) => !h.archived).toList();

  Habit? habitById(String id) {
    for (final h in habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  bool isChecked(Habit h, DateTime d) => checks[dayKey(d)]?.contains(h.id) ?? false;

  void toggleHabit(Habit h, DateTime d) {
    final set = checks.putIfAbsent(dayKey(d), () => <String>{});
    if (!set.remove(h.id)) set.add(h.id);
    _save();
  }

  void addHabit(Habit h) {
    habits.add(h);
    _save();
  }

  void updateHabit() => _save();

  void archiveHabit(Habit h) {
    h.archived = true;
    _save();
  }

  int streak(Habit h, DateTime today) {
    var d = dateOnly(today);
    // اليوم الحالي لا يكسر السلسلة إذا لم يُنجز بعد
    if (!isChecked(h, d)) d = d.subtract(const Duration(days: 1));
    var count = 0;
    for (var i = 0; i < 400; i++) {
      if (!h.appliesOn(d)) {
        d = d.subtract(const Duration(days: 1));
        continue;
      }
      if (!isChecked(h, d)) break;
      count++;
      d = d.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// نسبة الإنجاز في يوم (0..1)
  double dayProgress(DateTime d) {
    final applicable = activeHabits.where((h) => h.appliesOn(d)).toList();
    if (applicable.isEmpty) return 0;
    final done = applicable.where((h) => isChecked(h, d)).length;
    return done / applicable.length;
  }

  double weekProgress(DateTime d) {
    var total = 0, done = 0;
    for (final day in weekDays(d)) {
      for (final h in activeHabits.where((h) => h.appliesOn(day))) {
        total++;
        if (isChecked(h, day)) done++;
      }
    }
    return total == 0 ? 0 : done / total;
  }

  // ---------------- الأهداف ----------------

  List<Goal> goalsFor(String scope, String period, {String? aspect}) => goals
      .where((g) => g.scope == scope && g.period == period && (aspect == null || g.aspect == aspect))
      .toList();

  void addGoal(Goal g) {
    goals.add(g);
    _save();
  }

  void toggleGoal(Goal g) {
    g.progress = g.done ? 0 : 100;
    _save();
  }

  void setGoalProgress(Goal g, int progress) {
    g.progress = progress.clamp(0, 100);
    _save();
  }

  void updateGoal() => _save();

  void deleteGoal(Goal g) {
    goals.remove(g);
    _save();
  }

  void addAspect(String name) {
    if (name.trim().isEmpty || aspects.contains(name.trim())) return;
    aspects.add(name.trim());
    _save();
  }

  void removeAspect(String name) {
    aspects.remove(name);
    _save();
  }

  // ---------------- اليوميات ----------------

  List<JournalEntry> get journalSorted {
    final l = List.of(journal);
    l.sort((a, b) => b.date.compareTo(a.date));
    return l;
  }

  void saveEntry(JournalEntry e) {
    if (!journal.contains(e)) journal.add(e);
    _save();
  }

  void deleteEntry(JournalEntry e) {
    journal.remove(e);
    _save();
  }

  void toggleFavorite(JournalEntry e) {
    e.favorite = !e.favorite;
    _save();
  }

  // ---------------- الذكريات ----------------

  List<Memory> memoriesFor(DateTime now) {
    final today = dateOnly(now);
    final result = <Memory>[];
    final seen = <String>{};

    void addEntry(JournalEntry e, String label) {
      if (seen.add(e.id)) {
        result.add(Memory(
          label: label,
          title: e.title.isEmpty ? 'تدوينة ${formatShort(e.date)}' : e.title,
          body: e.body,
          date: e.date,
          entry: e,
        ));
      }
    }

    final past = journal.where((e) => dateOnly(e.date).isBefore(today)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    for (final e in past) {
      final d = dateOnly(e.date);
      if (d.month == today.month && d.day == today.day) {
        addEntry(e, 'في مثل هذا اليوم ${timeAgo(d, today)}');
      } else if (d.day == today.day) {
        addEntry(e, 'في مثل هذا اليوم ${timeAgo(d, today)}');
      } else if (today.difference(d).inDays == 7) {
        addEntry(e, 'قبل أسبوع بالضبط');
      }
    }

    // الأيام المثالية السابقة في نفس اليوم من الشهر
    days.forEach((k, log) {
      final d = parseDayKey(k);
      if (log.rating == 3 && d.isBefore(today) && d.day == today.day) {
        result.add(Memory(
          label: 'يوم مثالي ${timeAgo(d, today)} ✨',
          title: formatDate(d),
          body: log.intention.isEmpty ? 'كان يومًا مثاليًا، كرّره اليوم!' : log.intention,
          date: d,
        ));
      }
    });

    // إن لم توجد ذكرى بالتاريخ، نعرض تدوينة مفضلة قديمة تتغير كل يوم
    if (result.isEmpty) {
      final favs = past.where((e) => e.favorite && today.difference(dateOnly(e.date)).inDays >= 7).toList();
      if (favs.isNotEmpty) {
        final dayOfYear = today.difference(DateTime(today.year)).inDays;
        addEntry(favs[dayOfYear % favs.length], 'ذكرى مفضلة ${timeAgo(favs[dayOfYear % favs.length].date, today)} ❤️');
      }
    }
    return result;
  }

  // ---------------- الفريق والمنافسات ----------------

  void addMember(String name) {
    members.add(Member(id: newId(), name: name.trim()));
    _save();
  }

  void removeMember(Member m) {
    if (m.isMe) return;
    members.remove(m);
    for (final c in competitions) {
      c.bonus.remove(m.id);
    }
    _save();
  }

  void addCompetition(Competition c) {
    competitions.add(c);
    _save();
  }

  void deleteCompetition(Competition c) {
    competitions.remove(c);
    _save();
  }

  void addBonus(Competition c, Member m, int delta) {
    c.bonus[m.id] = (c.bonus[m.id] ?? 0) + delta;
    _save();
  }

  List<String> myCheckedNames(String key) => (checks[key] ?? const <String>{})
      .map((id) => habitById(id)?.name)
      .whereType<String>()
      .toList();

  int _pointsForName(String name) {
    for (final h in habits) {
      if (h.name == name) return h.points;
    }
    return 1;
  }

  int scoreFor(Competition c, Member m) {
    final names = c.habitNames.toSet();
    var total = 0;
    final end = dateOnly(c.end);
    for (var d = dateOnly(c.start); !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
      final k = dayKey(d);
      final done = m.isMe ? myCheckedNames(k) : (m.checks[k] ?? const <String>[]);
      for (final n in done) {
        if (names.contains(n)) total += _pointsForName(n);
      }
    }
    return total + (c.bonus[m.id] ?? 0);
  }

  List<MapEntry<Member, int>> leaderboard(Competition c) {
    final l = members.map((m) => MapEntry(m, scoreFor(c, m))).toList();
    l.sort((a, b) => b.value.compareTo(a.value));
    return l;
  }

  static const _codePrefix = 'RIHLA:';

  /// كود يحمل إنجازات آخر 60 يومًا، يرسله العضو لزملائه (واتساب مثلًا)
  String myProgressCode() {
    final since = dateOnly(DateTime.now()).subtract(const Duration(days: 60));
    final c = <String, List<String>>{};
    checks.forEach((k, _) {
      if (!parseDayKey(k).isBefore(since)) {
        final names = myCheckedNames(k);
        if (names.isNotEmpty) c[k] = names;
      }
    });
    final payload = jsonEncode({'v': 1, 'n': me.name, 'c': c});
    return _codePrefix + base64Url.encode(utf8.encode(payload));
  }

  /// يستورد كود عضو ويعيد اسمه. يرمي FormatException لو الكود غير صالح.
  String importProgressCode(String code) {
    final trimmed = code.trim();
    final start = trimmed.indexOf(_codePrefix);
    if (start < 0) throw const FormatException('الكود غير صحيح');
    final body = trimmed.substring(start + _codePrefix.length).split(RegExp(r'\s')).first;
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(body)))) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('الكود غير صحيح');
    }
    final name = (data['n'] as String? ?? '').trim();
    if (name.isEmpty) throw const FormatException('الكود لا يحتوي اسمًا');
    final incoming = (data['c'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, (v as List).cast<String>()),
    );
    Member? member;
    for (final m in members) {
      if (!m.isMe && m.name.trim() == name) member = m;
    }
    if (member == null) {
      member = Member(id: newId(), name: name);
      members.add(member);
    }
    member.checks.addAll(incoming);
    member.lastSync = DateTime.now();
    _save();
    return name;
  }
}
