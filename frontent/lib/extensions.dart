import 'package:flutter/material.dart';
import 'package:diacritic/diacritic.dart';
import 'package:intl/intl.dart';

extension InternationalString on String {
  int diacriticCompareTo(String other) => removeDiacritics(toLowerCase())
      .compareTo(removeDiacritics(other.toLowerCase()));
}

extension TimeOfDayConverter on TimeOfDay {
  String to24hours() {
    final hour = this.hour.toString().padLeft(2, "0");
    final min = minute.toString().padLeft(2, "0");
    return "$hour:$min";
  }
}

extension DateTimeExtension on DateTime {
  bool isSameDate(DateTime other) {
    return year == other.year && month == other.month && day == other.day;
  }

  DateTime applyDate(DateTime other) {
    return DateTime(other.year, other.month, other.day, hour, minute);
  }

  DateTime applyTime(TimeOfDay time) {
    return DateTime(year, month, day, time.hour, time.minute);
  }

  /// Parses a datetime string assuming it represents UTC Datetime
  static DateTime parseUtc(String formattedDate) {
    if (formattedDate.endsWith('z') || formattedDate.endsWith('Z')) {
      return DateTime.parse(formattedDate);
    }
    return DateTime.parse('${formattedDate}z');
  }

  /// Like [parseUtc] but returns null instead of throwing an error
  /// when called on an invalud string.
  static DateTime? tryParseUtc(String? formattedDate) {
    if (formattedDate != null) {
      if (formattedDate.endsWith('z') || formattedDate.endsWith('Z')) {
        return DateTime.tryParse(formattedDate);
      }
      return DateTime.tryParse('${formattedDate}z');
    }
    return null;
  }

  /// Formats a DateTime depending on how far it is from DateTime.now().
  ///
  /// Used for chat messages. Call D the duration between DateTime.now() and
  /// the date the message has been posted. This function returns:
  /// If D < 23 hours: only the time of day of the message
  /// Else, if D < 6 days: the time and day of the week
  /// Else, if D < 364 days: the month and day of the month
  /// Else (D >= 1 year): the date of the message with year, month number and day number.
  String toContextualString(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    DateFormat formatter;
    final now = DateTime.now();
    final Duration timeSince = now.difference(this);
    if (timeSince < const Duration(hours: 23)) {
      // not 1 day because people may not know exactly what time it is
      formatter = DateFormat.Hm(locale);
    } else {
      // if it's Tuesday 15:00 now, I don't want the value to change between
      // Tuesday last week at 14:00 and Tuesday last week at 16:00
      // so I set the limit at Wednesday 00:00
      DateTime weekago = now.subtract(const Duration(days: 6));
      weekago = weekago.applyTime(const TimeOfDay(hour: 0, minute: 0));
      if (isAfter(weekago)) {
        formatter = DateFormat.E(locale);
      } else if (timeSince <= const Duration(days: 364)) {
        formatter = DateFormat.MMMMd(locale);
      } else {
        formatter = DateFormat.yMd(locale); // not tested yet
      }
    }
    return formatter.format(toLocal());
  }
}
