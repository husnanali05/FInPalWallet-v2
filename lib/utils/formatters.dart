import 'package:intl/intl.dart';

// Global currency setting — can be 'IDR' or 'USD'.
// Updated by the Settings screen.
String globalAppCurrency = 'IDR';

// Global Full Privacy Masking setting — obscures amounts across all screens.
bool globalPrivacyMask = false;

// Global user-defined categories — loaded from SharedPreferences on startup.
List<Map<String, dynamic>> globalUserCategories = [];

String getMaskedFullCurrency() =>
    globalAppCurrency == 'USD' ? '\$ ••••••' : 'Rp ••••••';

/// Returns an abbreviated currency-formatted string.
///
/// Examples (IDR):  75000 → "75k",  1500000 → "1.5jt"
/// Examples (USD):  1500  → "$1K",  2000000 → "$2M"
String formatRupiah(double val, {bool respectPrivacy = true}) {
  if (respectPrivacy && globalPrivacyMask) {
    return '••••';
  }
  if (globalAppCurrency == 'USD') {
    if (val >= 1000000) {
      return '\$${(val / 1000000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}M';
    }
    if (val >= 1000) return '\$${(val / 1000).toStringAsFixed(0)}K';
    return '\$${val.toStringAsFixed(0)}';
  }

  if (val >= 1000000) {
    return '${(val / 1000000).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}jt';
  }
  if (val >= 1000) return '${(val / 1000).toStringAsFixed(0)}k';
  return val.toStringAsFixed(0);
}

/// Returns a fully formatted currency string with symbol and separators.
///
/// Examples (IDR): "Rp 75.000"
/// Examples (USD): "$75.00"
String formatFullRupiah(double val, {bool respectPrivacy = true}) {
  if (respectPrivacy && globalPrivacyMask) {
    return getMaskedFullCurrency();
  }
  if (globalAppCurrency == 'USD') {
    return NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2).format(val);
  }
  return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0).format(val);
}

/// Returns the emoji associated with a given category name.
/// Checks user-defined categories first, then falls back to defaults.
String getCategoryEmoji(String category) {
  try {
    final match = globalUserCategories.firstWhere(
      (c) =>
          c['key'].toString().toLowerCase() == category.toLowerCase() ||
          c['name'].toString().toLowerCase() == category.toLowerCase(),
      orElse: () => {},
    );
    if (match.isNotEmpty && match['emoji'] != null) {
      return match['emoji'] as String;
    }
  } catch (_) {}

  switch (category.toLowerCase()) {
    case 'semua pengeluaran': return '📊';
    case 'semua pemasukan':  return '💰';
    case 'food':             return '🍜';
    case 'fashion':          return '👗';
    case 'entertainment':    return '🎮';
    case 'transport':        return '🚌';
    case 'tech':             return '💻';
    case 'shopping':         return '🛍️';
    case 'savings':          return '🐖';
    case 'health':           return '🏥';
    case 'income':           return '💰';
    default:                 return '💳';
  }
}
