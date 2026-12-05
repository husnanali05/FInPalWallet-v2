/// Parses Rupiah, USD, or Indonesian shorthand monetary inputs into a
/// non-negative [double].
///
/// Examples:
/// - `"75.000"` -> `75000.0`
/// - `"1.500.000"` -> `1500000.0`
/// - `"Rp 25.000,00"` -> `25000.0`
/// - `"75.000,50"` -> `75000.5`
/// - `"75k"` -> `75000.0`
/// - `"30rb"` / `"30ribu"` -> `30000.0`
/// - `"1.5jt"` / `"1,5 juta"` -> `1500000.0`
/// - `"75,000.50"` -> `75000.5`
/// - `"-100"`, `null`, `"abc"` -> `0.0`
double parseRupiahAmount(dynamic raw) {
  if (raw == null) return 0.0;

  if (raw is num) {
    final val = raw.toDouble();
    if (!val.isFinite || val <= 0) return 0.0;
    return (val * 100).roundToDouble() / 100;
  }

  if (raw is! String) return 0.0;

  var text = raw.trim().toLowerCase();
  if (text.isEmpty || text.startsWith('-')) return 0.0;

  text = text.replaceAll(RegExp(r'rp\.?|idr|\$'), '').trim();
  if (text.startsWith('-')) return 0.0;

  var multiplier = 1.0;
  if (RegExp(r'(juta|jt)\b').hasMatch(text)) {
    multiplier = 1000000.0;
    text = text.replaceAll(RegExp(r'(juta|jt)'), '').trim();
  } else if (RegExp(r'(ribu|rb|k)\b').hasMatch(text)) {
    multiplier = 1000.0;
    text = text.replaceAll(RegExp(r'(ribu|rb|k)'), '').trim();
  }

  final cleaned = text.replaceAll(RegExp(r'[^0-9.,]'), '');
  if (cleaned.isEmpty) return 0.0;

  double? numericValue;

  if (multiplier > 1.0) {
    numericValue = double.tryParse(cleaned.replaceAll(',', '.'));
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$').hasMatch(cleaned)) {
    // Indonesian formatted: "75.000", "1.500.000", "75.000,50"
    final normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
    numericValue = double.tryParse(normalized);
  } else if (RegExp(r'^\d{1,3}(,\d{3})+(\.\d{1,2})?$').hasMatch(cleaned)) {
    // US formatted: "75,000" or "75,000.50"
    final normalized = cleaned.replaceAll(',', '');
    numericValue = double.tryParse(normalized);
  } else if (cleaned.contains(',') && !cleaned.contains('.')) {
    final parts = cleaned.split(',');
    if (parts.length == 2 && parts[1].length == 3 && parts[0].length <= 3) {
      numericValue = double.tryParse(parts.join(''));
    } else {
      numericValue = double.tryParse(cleaned.replaceAll(',', '.'));
    }
  } else if ('.'.allMatches(cleaned).length > 1) {
    // Multiple dots without comma: "1.500.000"
    numericValue = double.tryParse(cleaned.replaceAll('.', ''));
  } else {
    final parts = cleaned.split('.');
    if (parts.length == 2 &&
        parts[1].length == 3 &&
        parts[0].isNotEmpty &&
        parts[0].length <= 3) {
      // Single dot with exact 3 trailing digits: "75.000" -> thousands separator
      numericValue = double.tryParse(parts.join(''));
    } else {
      numericValue = double.tryParse(cleaned);
    }
  }

  if (numericValue == null || !numericValue.isFinite || numericValue <= 0) {
    return 0.0;
  }

  final result = numericValue * multiplier;
  return (result * 100).roundToDouble() / 100;
}
