import 'package:flutter/material.dart';

import '../theme.dart';

/// عنوان على شكل الكبسولة المستخدمة في المفكرة: ✱ ✱ [ العنوان ] ✱ ✱
class PillTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const PillTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              border: Border.all(color: RihlaColors.ink, width: 1.6),
              borderRadius: BorderRadius.circular(30),
              color: Colors.white,
            ),
            child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          ),
          const SizedBox(width: 8),
          const Text('✱ ✱ ✱', style: TextStyle(color: RihlaColors.green, fontSize: 13)),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyHint(this.text, {super.key, this.icon = Icons.edit_note});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        children: [
          Icon(icon, size: 36, color: RihlaColors.dot),
          const SizedBox(height: 6),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black45)),
        ],
      ),
    );
  }
}

/// شريط تنقل بين فترات (يوم/أسبوع/شهر)
class PeriodNavigator extends StatelessWidget {
  final String label;
  final String? subLabel;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback? onToday;
  const PeriodNavigator({
    super.key,
    required this.label,
    this.subLabel,
    required this.onPrev,
    required this.onNext,
    this.onToday,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // في الواجهة العربية "السابق" على اليمين
        IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_right), tooltip: 'السابق'),
        Expanded(
          child: InkWell(
            onTap: onToday,
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                if (subLabel != null)
                  Text(subLabel!, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ),
        IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_left), tooltip: 'التالي'),
      ],
    );
  }
}

Future<String?> promptText(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
  int maxLines = 1,
}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        maxLines: maxLines,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: maxLines == 1 ? (v) => Navigator.pop(ctx, v) : null,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('حفظ')),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('نعم')),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

/// شريط تقدم صغير بلون الهوية
class ProgressBar extends StatelessWidget {
  final double value;
  final double height;
  const ProgressBar(this.value, {super.key, this.height = 8});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: RihlaColors.soft,
        color: RihlaColors.green,
      ),
    );
  }
}
