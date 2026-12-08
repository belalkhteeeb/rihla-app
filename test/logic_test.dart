import 'package:flutter_test/flutter_test.dart';
import 'package:rihla_app/models.dart';
import 'package:rihla_app/state.dart';
import 'package:rihla_app/utils/dates.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('الأسبوع يبدأ يوم السبت', () {
    // 2026-12-08 يوم ثلاثاء → بداية الأسبوع السبت 2026-12-05
    expect(dayKey(weekStart(DateTime(2026, 12, 8))), '2026-12-05');
    expect(dayKey(weekStart(DateTime(2026, 12, 5))), '2026-12-05');
    expect(dayKey(weekStart(DateTime(2026, 12, 11))), '2026-12-05'); // الجمعة
  });

  test('كود التقدم ينقل الإنجازات وتُحسب النقاط في المنافسة', () async {
    SharedPreferences.setMockInitialValues({});
    final a = AppState();
    await a.load();
    a.setUserName('أحمد');
    final today = dateOnly(DateTime.now());
    final fajr = a.habits.firstWhere((h) => h.name == 'صلاة الفجر');
    a.toggleHabit(fajr, today);

    final code = a.myProgressCode();

    SharedPreferences.setMockInitialValues({});
    final b = AppState();
    await b.load();
    b.setUserName('سارة');
    final name = b.importProgressCode('رسالة واتساب\n$code');
    expect(name, 'أحمد');

    final comp = Competition(
      id: newId(),
      title: 'تحدي الفجر',
      habitNames: ['صلاة الفجر'],
      start: today,
      end: today.add(const Duration(days: 6)),
    );
    b.addCompetition(comp);
    final board = b.leaderboard(comp);
    expect(board.first.key.name, 'أحمد');
    expect(board.first.value, fajr.points);
  });

  test('نسبة تقدم الأهداف وتوافق البيانات القديمة', () {
    final old = Goal.fromJson({'id': 'a', 'scope': 'month', 'period': '2026-12', 'title': 'قديم', 'done': true});
    expect(old.progress, 100);
    expect(old.done, isTrue);
    final g = Goal(id: 'b', scope: 'week', period: '2026-12-05', title: 'جديد', progress: 50);
    expect(g.done, isFalse);
    expect(goalsProgress([old, g]), 0.75);
    expect(Goal.fromJson(g.toJson()).progress, 50);
  });

  test('نسبة تقدم المهام وتوافق البيانات القديمة', () {
    final old = Task.fromJson({'id': 'a', 'date': '2026-12-09', 'title': 'قديمة', 'done': true});
    expect(old.progress, 100);
    expect(old.done, isTrue);
    final t = Task(id: 'b', date: '2026-12-09', title: 'جديدة', progress: 25);
    expect(t.done, isFalse);
    expect(tasksProgress([old, t]), 0.625);
    expect(Task.fromJson(t.toJson()).progress, 25);
  });

  test('الذكريات: تدوينة في نفس اليوم من شهر سابق', () async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState();
    await s.load();
    final now = DateTime(2026, 12, 8);
    s.saveEntry(JournalEntry(id: newId(), date: DateTime(2026, 11, 8), title: 'بداية الرحلة'));
    final m = s.memoriesFor(now);
    expect(m, isNotEmpty);
    expect(m.first.title, 'بداية الرحلة');
  });
}
