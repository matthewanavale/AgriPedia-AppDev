// ignore_for_file: file_names

/// Reads a stored date in the form month/day/year. Gives null if it is not a
/// real date with a year of four digits, from the year 2000.
DateTime? readCropDate(String stored) {
  final match = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(stored);
  if (match == null) return null;
  final month = int.parse(match[1]!);
  final day = int.parse(match[2]!);
  final date = DateTime(int.parse(match[3]!), month, day);
  // DateTime changes 02/30 to 03/01, so a date that moved is not real.
  if (date.year < 2000 || date.month != month || date.day != day) return null;
  return date;
}

/// Writes a date as `MM/DD/YYYY`.
String writeCropDate(DateTime date) {
  final month = '${date.month}'.padLeft(2, '0');
  final day = '${date.day}'.padLeft(2, '0');
  return '$month/$day/${date.year}';
}
