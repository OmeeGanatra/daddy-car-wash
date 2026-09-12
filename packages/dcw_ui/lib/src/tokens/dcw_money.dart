import 'package:dcw_core/dcw_core.dart';
import 'package:intl/intl.dart';

/// Formats money for display.
///
/// Lives at the UI edge deliberately: `dcw_core` does arithmetic and knows
/// nothing about locales, so a rupee symbol can never leak into a calculation.
abstract final class DcwMoney {
  /// Indian digit grouping — 1,23,456 rather than 123,456.
  static final NumberFormat _rupees = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _rupeesWithPaise = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// `₹1,23,456`. Use wherever paise would be noise — service prices, totals
  /// on a card.
  static String format(Paise amount) {
    final sign = amount.isNegative ? '−' : '';
    return '$sign${_rupees.format(amount.value.abs() / 100)}';
  }

  /// `₹809.95`. Use on invoices and anywhere the exact figure is the point.
  static String formatExact(Paise amount) {
    final sign = amount.isNegative ? '−' : '';
    return '$sign${_rupeesWithPaise.format(amount.value.abs() / 100)}';
  }

  /// `− ₹150` for a discount line, `+ ₹49` for a surcharge.
  static String formatSigned(Paise amount) =>
      amount.isNegative ? '− ${format(-amount)}' : '+ ${format(amount)}';
}
