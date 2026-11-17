/// Formatting helpers.
library;

/// 7500 → "₱75.00". [whole] drops ".00": 7500 → "₱75".
String peso(int centavos, {bool whole = false}) {
  final pesos = centavos ~/ 100;
  final cents = (centavos % 100).toString().padLeft(2, '0');
  final grouped = pesos.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ',',
      );
  if (whole && cents == '00') return '₱$grouped';
  return '₱$grouped.$cents';
}

/// 12:05 → "12:05", 13:10 → "1:10".
String clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String amPm(DateTime t) => t.hour < 12 ? 'AM' : 'PM';

/// "12:00 – 12:10 PM".
String slotRange(DateTime start, DateTime end) =>
    '${clock(start)} – ${clock(end)} ${amPm(end)}';

/// Minutes after midnight → "5:00 PM".
String minutesToTime(int minutes) {
  final t = DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60);
  return '${clock(t)} ${amPm(t)}';
}
