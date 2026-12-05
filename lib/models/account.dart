import 'dart:convert';
import 'package:flutter/material.dart';

/// A user-managed wallet account (e.g. Bank BCA, GoPay, Dompet Cash).
class FinAccount {
  final String id;
  String name;
  double balance;
  int? iconCodePoint;
  String? iconFontFamily;
  String? emoji;
  String? customIconBase64;

  FinAccount({
    required this.id,
    required this.name,
    required this.balance,
    this.iconCodePoint,
    this.iconFontFamily,
    this.emoji,
    this.customIconBase64,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'balance': balance,
        'iconCodePoint': iconCodePoint,
        'iconFontFamily': iconFontFamily,
        'emoji': emoji,
        'customIconBase64': customIconBase64,
      };

  factory FinAccount.fromJson(Map<String, dynamic> j) => FinAccount(
        id: j['id'] as String,
        name: j['name'] as String,
        balance: (j['balance'] as num).toDouble(),
        iconCodePoint: j['iconCodePoint'] as int?,
        iconFontFamily: j['iconFontFamily'] as String?,
        emoji: j['emoji'] as String?,
        customIconBase64: j['customIconBase64'] as String?,
      );
}

/// Budget category metadata constants.
const List<Map<String, String>> budgetCategories = [
  {'key': 'Food', 'label': 'Makanan', 'emoji': '🍜'},
  {'key': 'Transport', 'label': 'Transportasi', 'emoji': '🚌'},
  {'key': 'Shopping', 'label': 'Belanja', 'emoji': '🛍️'},
  {'key': 'Entertainment', 'label': 'Hiburan', 'emoji': '🎮'},
  {'key': 'Fashion', 'label': 'Fashion', 'emoji': '👗'},
  {'key': 'Tech', 'label': 'Teknologi', 'emoji': '💻'},
  {'key': 'Savings', 'label': 'Tabungan', 'emoji': '🐖'},
  {'key': 'Health', 'label': 'Kesehatan', 'emoji': '🏥'},
];

/// Builds an account icon widget — supports custom image, Material icon, or emoji fallback.
Widget buildAccountIcon(
  FinAccount acc, {
  required Color accentColor,
  double size = 18,
}) {
  if (acc.customIconBase64 != null && acc.customIconBase64!.isNotEmpty) {
    try {
      final bytes = base64Decode(acc.customIconBase64!);
      return Image.memory(bytes, width: size * 1.2, height: size * 1.2, fit: BoxFit.contain);
    } catch (_) {}
  }

  if (acc.iconCodePoint != null) {
    return Icon(
      IconData(acc.iconCodePoint!, fontFamily: acc.iconFontFamily ?? 'MaterialIcons'),
      color: accentColor,
      size: size,
    );
  }

  if (acc.emoji != null && acc.emoji!.isNotEmpty) {
    return Text(acc.emoji!, style: TextStyle(fontSize: size));
  }

  return Icon(Icons.account_balance_wallet_rounded, color: accentColor, size: size);
}
