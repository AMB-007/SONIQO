import '../models/smart_playlist.dart';

/// Result container preserving classification evidence, confidence, and source.
class LanguageClassificationResult {
  final String language;
  final bool isVerified;
  final String source;
  final double confidence;
  final String? secondaryLanguages;
  final String evidence;

  const LanguageClassificationResult({
    required this.language,
    this.isVerified = false,
    required this.source,
    this.confidence = 0.0,
    this.secondaryLanguages,
    this.evidence = '',
  });

  @override
  String toString() =>
      'LanguageClassificationResult(language: $language, source: $source, confidence: $confidence, verified: $isVerified)';
}

/// Robust layered classification engine implementing strict priority order:
/// A. User-verified language
/// B. Previously manually assigned language
/// C. Reliable embedded metadata (TLAN, LANGUAGE, LANG)
/// D. Trusted language tags and aliases
/// E. Textual Unicode script detection
/// F. Safe Unknown / Other fallback
class LanguageClassificationService {
  // Alias mappings to standard core languages
  static final Map<String, String> _aliasMap = {
    // Malayalam
    'malayalam': MusicLanguages.malayalam,
    'mal': MusicLanguages.malayalam,
    'ml': MusicLanguages.malayalam,
    'malayam': MusicLanguages.malayalam,
    'mala': MusicLanguages.malayalam,
    'മലയാളം': MusicLanguages.malayalam,

    // Tamil
    'tamil': MusicLanguages.tamil,
    'tam': MusicLanguages.tamil,
    'ta': MusicLanguages.tamil,
    'thamizh': MusicLanguages.tamil,
    'தமிழ்': MusicLanguages.tamil,

    // Hindi
    'hindi': MusicLanguages.hindi,
    'hin': MusicLanguages.hindi,
    'hi': MusicLanguages.hindi,
    'hindustani': MusicLanguages.hindi,
    'bollywood': MusicLanguages.hindi,
    'हिंदी': MusicLanguages.hindi,
    'हिन्दी': MusicLanguages.hindi,

    // English
    'english': MusicLanguages.english,
    'eng': MusicLanguages.english,
    'en': MusicLanguages.english,
    'en-us': MusicLanguages.english,
    'en-gb': MusicLanguages.english,
    'en-in': MusicLanguages.english,
    'international': MusicLanguages.english,
    'western': MusicLanguages.english,
  };

  /// Normalizes any language string or alias to a canonical language category.
  static String normalize(String? input) {
    if (input == null) return MusicLanguages.unknown;
    final clean = input.trim().toLowerCase();
    if (clean.isEmpty) return MusicLanguages.unknown;

    if (_aliasMap.containsKey(clean)) {
      return _aliasMap[clean]!;
    }

    for (final entry in _aliasMap.entries) {
      if (clean == entry.key || clean.contains(entry.key)) {
        return entry.value;
      }
    }

    for (final std in MusicLanguages.all) {
      if (std.toLowerCase() == clean) {
        return std;
      }
    }

    return MusicLanguages.unknown;
  }

  /// Classifies audio track language following strict non-destructive layers.
  static LanguageClassificationResult classify({
    String? existingLanguage,
    bool existingVerified = false,
    String? rawLanguageTag,
    List<String> rawGenres = const [],
    String? title,
    String? album,
    String? artist,
    String? comments,
  }) {
    // Priority A: User-verified language (survives all scans and refreshes)
    if (existingVerified && existingLanguage != null && existingLanguage.trim().isNotEmpty) {
      final norm = normalize(existingLanguage);
      return LanguageClassificationResult(
        language: norm,
        isVerified: true,
        source: 'USER_VERIFIED',
        confidence: 1.0,
        evidence: 'User explicitly verified language as $norm',
      );
    }

    // Priority B: Previously manually assigned language
    if (existingLanguage != null &&
        existingLanguage.trim().isNotEmpty &&
        normalize(existingLanguage) != MusicLanguages.unknown) {
      final norm = normalize(existingLanguage);
      return LanguageClassificationResult(
        language: norm,
        isVerified: false,
        source: 'MANUAL_ASSIGNMENT',
        confidence: 0.95,
        evidence: 'Preserved previously assigned language $norm',
      );
    }

    // Priority C: Reliable embedded metadata (ID3 TLAN, Vorbis LANGUAGE/LANG)
    if (rawLanguageTag != null && rawLanguageTag.trim().isNotEmpty) {
      final parsed = _parseEmbeddedLanguageTag(rawLanguageTag);
      if (parsed != null) {
        return LanguageClassificationResult(
          language: parsed.primary,
          secondaryLanguages: parsed.secondary,
          isVerified: false,
          source: 'EMBEDDED_METADATA',
          confidence: 0.92,
          evidence: 'Parsed embedded metadata tag: "$rawLanguageTag"',
        );
      }
    }

    // Priority D: Genre-based metadata indicators
    for (final genre in rawGenres) {
      final cleanG = genre.trim().toLowerCase();
      if (_aliasMap.containsKey(cleanG)) {
        final norm = _aliasMap[cleanG]!;
        return LanguageClassificationResult(
          language: norm,
          isVerified: false,
          source: 'EMBEDDED_GENRE',
          confidence: 0.85,
          evidence: 'Found language in embedded genre: "$genre"',
        );
      }
    }

    // Priority E: Textual Unicode script inspection (Title & Album)
    final scriptResult = _detectUnicodeScript(title: title, album: album);
    if (scriptResult != null) {
      return scriptResult;
    }

    // Priority F: Unknown / Other (abstain rather than fabricate)
    return const LanguageClassificationResult(
      language: MusicLanguages.unknown,
      isVerified: false,
      source: 'DEFAULT_UNKNOWN',
      confidence: 0.0,
      evidence: 'No reliable embedded tags or native Unicode script detected',
    );
  }

  /// Parses comma, slash, or space-separated language tags (e.g., "mal/tam" or "eng, hin").
  static ({String primary, String? secondary})? _parseEmbeddedLanguageTag(String tag) {
    final clean = tag.replaceAll(RegExp(r'[\(\)\[\]\{\}]'), ' ').trim();
    final parts = clean
        .split(RegExp(r'[,;/|\s]+'))
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toList();

    if (parts.isEmpty) return null;

    final List<String> matched = [];
    for (final p in parts) {
      final norm = normalize(p);
      if (norm != MusicLanguages.unknown && !matched.contains(norm)) {
        matched.add(norm);
      }
    }

    if (matched.isEmpty) return null;

    final primary = matched.first;
    final secondary = matched.length > 1 ? matched.sublist(1).join(', ') : null;
    return (primary: primary, secondary: secondary);
  }

  /// Inspects strings for native Unicode scripts of supported languages.
  static LanguageClassificationResult? _detectUnicodeScript({String? title, String? album}) {
    final combined = '${title ?? ''} ${album ?? ''}';
    if (combined.trim().isEmpty) return null;

    int malayalamCount = 0;
    int tamilCount = 0;
    int devanagariCount = 0;

    for (final rune in combined.runes) {
      // Malayalam: U+0D00 to U+0D7F
      if (rune >= 0x0D00 && rune <= 0x0D7F) {
        malayalamCount++;
      }
      // Tamil: U+0B80 to U+0BFF
      else if (rune >= 0x0B80 && rune <= 0x0BFF) {
        tamilCount++;
      }
      // Devanagari (Hindi): U+0900 to U+097F
      else if (rune >= 0x0900 && rune <= 0x097F) {
        devanagariCount++;
      }
    }

    const minChars = 2;

    if (malayalamCount >= minChars && malayalamCount >= tamilCount && malayalamCount >= devanagariCount) {
      return LanguageClassificationResult(
        language: MusicLanguages.malayalam,
        isVerified: false,
        source: 'UNICODE_SCRIPT',
        confidence: 0.90,
        evidence: 'Detected $malayalamCount Malayalam script characters in track text',
      );
    }

    if (tamilCount >= minChars && tamilCount >= malayalamCount && tamilCount >= devanagariCount) {
      return LanguageClassificationResult(
        language: MusicLanguages.tamil,
        isVerified: false,
        source: 'UNICODE_SCRIPT',
        confidence: 0.90,
        evidence: 'Detected $tamilCount Tamil script characters in track text',
      );
    }

    if (devanagariCount >= minChars && devanagariCount >= malayalamCount && devanagariCount >= tamilCount) {
      return LanguageClassificationResult(
        language: MusicLanguages.hindi,
        isVerified: false,
        source: 'UNICODE_SCRIPT',
        confidence: 0.90,
        evidence: 'Detected $devanagariCount Devanagari script characters in track text',
      );
    }

    return null;
  }
}
