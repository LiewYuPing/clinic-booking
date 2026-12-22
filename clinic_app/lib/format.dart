// Small helpers for showing dates, times and money.

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// Today's date at midnight (no time part).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 2026-12-28 — the date format the API expects.
String apiDate(DateTime d) => '${d.year}-${_twoDigits(d.month)}-${_twoDigits(d.day)}';

/// Mon, 28 Dec 2026
String prettyDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

/// "2026-12-28" from the API -> Mon, 28 Dec 2026
String prettyApiDate(String isoDate) => prettyDate(DateTime.parse(isoDate));

/// "09:00:00" from the API -> 09:00
String shortTime(String time) => time.length >= 5 ? time.substring(0, 5) : time;

/// 60 -> RM 60.00
String money(double amount) => 'RM ${amount.toStringAsFixed(2)}';
