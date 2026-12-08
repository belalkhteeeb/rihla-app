import 'package:hijri/hijri_calendar.dart';

/// أدوات التاريخ: الأسبوع يبدأ يوم السبت كما في المفكرة.
const arabicMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const hijriMonths = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
];

/// مفتاح هو DateTime.weekday (1 = الاثنين ... 7 = الأحد)
const arabicWeekdays = {
  1: 'الاثنين',
  2: 'الثلاثاء',
  3: 'الأربعاء',
  4: 'الخميس',
  5: 'الجمعة',
  6: 'السبت',
  7: 'الأحد',
};

/// ترتيب أيام الأسبوع في المفكرة: السبت ... الجمعة
const weekOrder = [6, 7, 1, 2, 3, 4, 5];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String two(int n) => n.toString().padLeft(2, '0');

String dayKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

String monthKey(DateTime d) => '${d.year}-${two(d.month)}';

DateTime parseDayKey(String k) {
  final p = k.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

DateTime weekStart(DateTime d) {
  final day = dateOnly(d);
  final diff = (day.weekday - DateTime.saturday) % 7;
  return day.subtract(Duration(days: diff));
}

List<DateTime> weekDays(DateTime d) {
  final s = weekStart(d);
  return List.generate(7, (i) => DateTime(s.year, s.month, s.day + i));
}

String formatDate(DateTime d) =>
    '${arabicWeekdays[d.weekday]} ${d.day} ${arabicMonths[d.month - 1]} ${d.year}';

String formatShort(DateTime d) => '${d.day} ${arabicMonths[d.month - 1]}';

String formatHijri(DateTime d) {
  final h = HijriCalendar.fromDate(d);
  return '${h.hDay} ${hijriMonths[h.hMonth - 1]} ${h.hYear} هـ';
}

String formatMonth(DateTime d) => '${arabicMonths[d.month - 1]} ${d.year}';

String formatWeek(DateTime d) {
  final days = weekDays(d);
  return 'من ${formatShort(days.first)} إلى ${formatShort(days.last)}';
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String timeAgo(DateTime past, DateTime now) {
  final days = dateOnly(now).difference(dateOnly(past)).inDays;
  if (days >= 365) {
    final y = days ~/ 365;
    return y == 1 ? 'منذ سنة' : (y == 2 ? 'منذ سنتين' : 'منذ $y سنوات');
  }
  if (days >= 30) {
    final m = days ~/ 30;
    return m == 1 ? 'منذ شهر' : (m == 2 ? 'منذ شهرين' : 'منذ $m أشهر');
  }
  if (days >= 7) {
    final w = days ~/ 7;
    return w == 1 ? 'منذ أسبوع' : (w == 2 ? 'منذ أسبوعين' : 'منذ $w أسابيع');
  }
  if (days == 1) return 'أمس';
  return 'منذ $days أيام';
}
