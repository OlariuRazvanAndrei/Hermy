/// Small helpers shared by the models.
/// Dates are exchanged with the backend as `YYYY-MM-DD` strings (Supabase `date`),
/// timestamps as ISO-8601.
library;

String dateToJson(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

String? dateToJsonOrNull(DateTime? date) => date == null ? null : dateToJson(date);

DateTime dateFromJson(dynamic value) => DateTime.parse(value as String);

DateTime? dateFromJsonOrNull(dynamic value) =>
    value == null ? null : DateTime.parse(value as String);

/// Backends (and JSON) are not always strict about int vs double vs string.
int intFromJson(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

/// Date without the time part, so two days can be compared with ==.
DateTime dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);
