/// Formats backend 4-Tier AI Router metadata into a compact UI badge label.
class AiProviderBadgeInfo {
  final String label;
  final String provider;
  final int tier;
  final bool fallbackUsed;

  const AiProviderBadgeInfo({
    required this.label,
    required this.provider,
    required this.tier,
    required this.fallbackUsed,
  });

  static AiProviderBadgeInfo? fromMeta(dynamic rawMeta) {
    if (rawMeta is! Map) return null;
    final meta = Map<String, dynamic>.from(rawMeta);
    final provider = (meta['provider'] ?? '').toString().trim().toLowerCase();
    final tier = (meta['tier'] as num?)?.toInt() ?? -1;
    final fallbackUsed = meta['fallbackUsed'] == true;

    if (provider.isEmpty && tier < 0) return null;

    if (tier == 0) {
      return AiProviderBadgeInfo(
        label: '🔑 BYOK',
        provider: provider,
        tier: 0,
        fallbackUsed: fallbackUsed,
      );
    }

    switch (provider) {
      case 'gemini':
        return AiProviderBadgeInfo(
          label: '⚡ Gemini • Tier 1',
          provider: provider,
          tier: tier > 0 ? tier : 1,
          fallbackUsed: fallbackUsed,
        );
      case 'groq':
        return AiProviderBadgeInfo(
          label: '🚀 Groq • Tier 2${fallbackUsed ? ' (Fallback)' : ''}',
          provider: provider,
          tier: tier > 0 ? tier : 2,
          fallbackUsed: fallbackUsed,
        );
      case 'openrouter':
        return AiProviderBadgeInfo(
          label: '🌐 OpenRouter • Tier 3${fallbackUsed ? ' (Fallback)' : ''}',
          provider: provider,
          tier: tier > 0 ? tier : 3,
          fallbackUsed: fallbackUsed,
        );
      case 'local-fallback':
        return const AiProviderBadgeInfo(
          label: '🧠 Smart Offline • Tier 4',
          provider: 'local-fallback',
          tier: 4,
          fallbackUsed: true,
        );
      default:
        return AiProviderBadgeInfo(
          label: '🤖 ${provider.toUpperCase()}',
          provider: provider,
          tier: tier,
          fallbackUsed: fallbackUsed,
        );
    }
  }
}
