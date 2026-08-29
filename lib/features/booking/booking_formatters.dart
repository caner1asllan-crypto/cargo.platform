import 'package:intl/intl.dart';

final NumberFormat _tryFormatter = NumberFormat.currency(
  locale: 'tr_TR',
  symbol: '₺',
  decimalDigits: 0,
);

String formatTry(int amount) => _tryFormatter.format(amount);

String formatBookingDate(DateTime value) =>
    DateFormat('dd.MM.yyyy • HH:mm').format(value);

String formatClock(Duration value) {
  final safeSeconds = value.inSeconds.clamp(0, 359999);
  final hours = safeSeconds ~/ 3600;
  final minutes = (safeSeconds % 3600) ~/ 60;
  final seconds = safeSeconds % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}
