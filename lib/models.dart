// نماذج البيانات. كل نموذج يتحول من وإلى JSON للحفظ على الجهاز.

int _idCounter = 0;
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${(_idCounter++).toRadixString(36)}';

class Task {
  final String id;
  String date; // yyyy-MM-dd
  String title;
  String note;
  String? from; // HH:mm
  String? to; // HH:mm
  /// نسبة الإنجاز من 0 إلى 100
  int progress;

  Task({
    required this.id,
    required this.date,
    required this.title,
    this.note = '',
    this.from,
    this.to,
    this.progress = 0,
  });

  bool get done => progress >= 100;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'note': note,
        'from': from,
        'to': to,
        'progress': progress,
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'],
        date: j['date'],
        title: j['title'] ?? '',
        note: j['note'] ?? '',
        from: j['from'],
        to: j['to'],
        // البيانات القديمة كانت تحفظ done فقط
        progress: (j['progress'] as num?)?.toInt() ?? ((j['done'] ?? false) == true ? 100 : 0),
      );
}

/// متوسط تقدم مجموعة مهام (0..1)
double tasksProgress(Iterable<Task> tasks) {
  if (tasks.isEmpty) return 0;
  return tasks.fold<int>(0, (sum, t) => sum + t.progress) / (tasks.length * 100);
}

class Habit {
  final String id;
  String name;
  String icon;
  bool isWorship;
  int points;
  /// أيام التطبيق (DateTime.weekday). فارغة = كل الأيام.
  List<int> weekdays;
  bool archived;

  Habit({
    required this.id,
    required this.name,
    this.icon = '✅',
    this.isWorship = true,
    this.points = 1,
    List<int>? weekdays,
    this.archived = false,
  }) : weekdays = weekdays ?? [];

  bool appliesOn(DateTime d) => weekdays.isEmpty || weekdays.contains(d.weekday);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'isWorship': isWorship,
        'points': points,
        'weekdays': weekdays,
        'archived': archived,
      };

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
        id: j['id'],
        name: j['name'] ?? '',
        icon: j['icon'] ?? '✅',
        isWorship: j['isWorship'] ?? true,
        points: j['points'] ?? 1,
        weekdays: (j['weekdays'] as List? ?? []).cast<int>(),
        archived: j['archived'] ?? false,
      );
}

/// تقييم اليوم كما في المفكرة
const dayRatings = ['بدون تقييم', 'يوم كافي', 'يوم مميز', 'يوم مثالي'];
const dayRatingIcons = ['○', '●', '☆', '✨'];

class DayLog {
  String intention; // اقتباس / تذكير مهم / تجديد نية
  int rating; // 0..3

  DayLog({this.intention = '', this.rating = 0});

  Map<String, dynamic> toJson() => {'intention': intention, 'rating': rating};

  factory DayLog.fromJson(Map<String, dynamic> j) =>
      DayLog(intention: j['intention'] ?? '', rating: j['rating'] ?? 0);
}

/// scope: month (أهداف الشهر حسب الجانب) | week (أهداف الأسبوع) | kin (صلة الرحم والتواصل)
class Goal {
  final String id;
  String scope;
  String period; // month: yyyy-MM , week/kin: yyyy-MM-dd لبداية الأسبوع
  String title;
  String note;
  String? aspect;
  /// نسبة الإنجاز من 0 إلى 100
  int progress;

  Goal({
    required this.id,
    required this.scope,
    required this.period,
    required this.title,
    this.note = '',
    this.aspect,
    this.progress = 0,
  });

  bool get done => progress >= 100;

  Map<String, dynamic> toJson() => {
        'id': id,
        'scope': scope,
        'period': period,
        'title': title,
        'note': note,
        'aspect': aspect,
        'progress': progress,
      };

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        id: j['id'],
        scope: j['scope'],
        period: j['period'],
        title: j['title'] ?? '',
        note: j['note'] ?? '',
        aspect: j['aspect'],
        // البيانات القديمة كانت تحفظ done فقط
        progress: (j['progress'] as num?)?.toInt() ?? ((j['done'] ?? false) == true ? 100 : 0),
      );
}

/// متوسط تقدم مجموعة أهداف (0..1)
double goalsProgress(Iterable<Goal> goals) {
  if (goals.isEmpty) return 0;
  return goals.fold<int>(0, (sum, g) => sum + g.progress) / (goals.length * 100);
}

const moods = ['😄', '🙂', '😐', '😔', '😢', '🤲'];

class JournalEntry {
  final String id;
  DateTime date;
  String title;
  String body;
  int mood; // index in moods, -1 = none
  List<String> tags;
  bool favorite;

  JournalEntry({
    required this.id,
    required this.date,
    this.title = '',
    this.body = '',
    this.mood = -1,
    List<String>? tags,
    this.favorite = false,
  }) : tags = tags ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'title': title,
        'body': body,
        'mood': mood,
        'tags': tags,
        'favorite': favorite,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        id: j['id'],
        date: DateTime.parse(j['date']),
        title: j['title'] ?? '',
        body: j['body'] ?? '',
        mood: j['mood'] ?? -1,
        tags: (j['tags'] as List? ?? []).cast<String>(),
        favorite: j['favorite'] ?? false,
      );
}

/// عضو في الفريق. للعضو "أنا" تُحسب النقاط مباشرة من متابعة العبادات.
/// لبقية الأعضاء تُحفظ إنجازاتهم من "كود التقدم" الذي يرسلونه.
class Member {
  final String id;
  String name;
  bool isMe;
  /// yyyy-MM-dd -> أسماء العبادات/العادات المنجزة
  Map<String, List<String>> checks;
  DateTime? lastSync;

  Member({
    required this.id,
    required this.name,
    this.isMe = false,
    Map<String, List<String>>? checks,
    this.lastSync,
  }) : checks = checks ?? {};

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isMe': isMe,
        'checks': checks,
        'lastSync': lastSync?.toIso8601String(),
      };

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        id: j['id'],
        name: j['name'] ?? '',
        isMe: j['isMe'] ?? false,
        checks: (j['checks'] as Map? ?? {}).map(
          (k, v) => MapEntry(k as String, (v as List).cast<String>()),
        ),
        lastSync: j['lastSync'] == null ? null : DateTime.parse(j['lastSync']),
      );
}

class Competition {
  final String id;
  String title;
  List<String> habitNames;
  DateTime start;
  DateTime end;
  /// نقاط إضافية يدوية لكل عضو (memberId -> نقاط)
  Map<String, int> bonus;

  Competition({
    required this.id,
    required this.title,
    required this.habitNames,
    required this.start,
    required this.end,
    Map<String, int>? bonus,
  }) : bonus = bonus ?? {};

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'habitNames': habitNames,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'bonus': bonus,
      };

  factory Competition.fromJson(Map<String, dynamic> j) => Competition(
        id: j['id'],
        title: j['title'] ?? '',
        habitNames: (j['habitNames'] as List? ?? []).cast<String>(),
        start: DateTime.parse(j['start']),
        end: DateTime.parse(j['end']),
        bonus: (j['bonus'] as Map? ?? {})
            .map((k, v) => MapEntry(k as String, (v as num).toInt())),
      );
}
