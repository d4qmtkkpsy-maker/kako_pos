import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final _idr = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String format(num amount) => _idr.format(amount);

  static String compact(num amount) {
    if (amount >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(1)}jt';
    } else if (amount >= 1000) {
      return 'Rp ${(amount / 1000).toStringAsFixed(0)}rb';
    }
    return format(amount);
  }
}

class DateFormatter {
  static final _dateFormat = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final _timeFormat = DateFormat('HH:mm', 'id_ID');
  static final _shortDate = DateFormat('d MMM yyyy', 'id_ID');
  static final _fullDateTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

  static String formatDate(DateTime date) => _dateFormat.format(date);
  static String formatTime(DateTime date) => _timeFormat.format(date);
  static String formatShort(DateTime date) => _shortDate.format(date);
  static String formatFull(DateTime date) => _fullDateTime.format(date);
}
