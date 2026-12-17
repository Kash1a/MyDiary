import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Locale-aware date/time helpers. Weekday abbreviations:
/// vi `T2`–`CN`, ja `月`–`日`, en `MON`–`SUN`.
class DateFormatters {
  DateFormatters._();

  static const _viWeekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _jaWeekdays = ['月', '火', '水', '木', '金', '土', '日'];
  static const _enWeekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  static String _code(BuildContext context) =>
      Localizations.localeOf(context).languageCode;

  static String weekdayAbbrev(BuildContext context, DateTime date) {
    final i = (date.weekday - 1) % 7;
    return switch (_code(context)) {
      'vi' => _viWeekdays[i],
      'ja' => _jaWeekdays[i],
      _ => _enWeekdays[i],
    };
  }

  static String timeHm(BuildContext context, DateTime date) =>
      DateFormat.Hm(Localizations.localeOf(context).toString()).format(date);

  static String monthYear(BuildContext context, DateTime date) =>
      DateFormat.yMMMM(Localizations.localeOf(context).toString()).format(date);

  static String fullDate(BuildContext context, DateTime date) =>
      DateFormat.yMMMMEEEEd(
        Localizations.localeOf(context).toString(),
      ).format(date);

  static String fullDateTime(BuildContext context, DateTime date) {
    final locale = Localizations.localeOf(context).toString();
    return '${DateFormat.yMMMMEEEEd(locale).format(date)} · ${DateFormat.Hm(locale).format(date)}';
  }

  static String weekdayAndTime(BuildContext context, DateTime date) {
    final locale = Localizations.localeOf(context).toString();
    return '${DateFormat.EEEE(locale).format(date)} · ${DateFormat.Hm(locale).format(date)}';
  }

  static String dayNumber(DateTime date) => '${date.day}';
}
