import 'song.dart';

/// Standard language categories supported by the smart music library.
class MusicLanguages {
  static const String malayalam = 'Malayalam';
  static const String tamil = 'Tamil';
  static const String hindi = 'Hindi';
  static const String english = 'English';
  static const String unknown = 'Unknown / Other';

  static const List<String> all = [
    malayalam,
    tamil,
    hindi,
    english,
    unknown,
  ];

  static bool isKnown(String? lang) {
    if (lang == null || lang.trim().isEmpty) return false;
    final norm = normalize(lang);
    return norm != unknown;
  }

  static String displayName(String? lang) {
    return normalize(lang);
  }

  static String normalize(String? lang) {
    if (lang == null || lang.trim().isEmpty) return unknown;
    final l = lang.trim().toLowerCase();

    // Malayalam aliases
    if (l == 'malayalam' || l == 'mal' || l == 'ml' || l == 'malayam' || l == 'mala' || l == 'മലയാളം') {
      return malayalam;
    }
    // Tamil aliases
    if (l == 'tamil' || l == 'tam' || l == 'ta' || l == 'thamizh' || l == 'தமிழ்') {
      return tamil;
    }
    // Hindi aliases
    if (l == 'hindi' || l == 'hin' || l == 'hi' || l == 'hindustani' || l == 'bollywood' || l == 'हिंदी' || l == 'हिन्दी') {
      return hindi;
    }
    // English aliases
    if (l == 'english' || l == 'eng' || l == 'en' || l == 'en-us' || l == 'en-gb' || l == 'en-in' || l == 'western' || l == 'international') {
      return english;
    }

    for (final std in all) {
      if (std.toLowerCase() == l) return std;
    }

    return unknown;
  }
}

/// Standard mood categories supported by the smart music library.
class MusicMoods {
  static const String happy = 'Happy';
  static const String sad = 'Sad';
  static const String romantic = 'Romantic';
  static const String calm = 'Calm';
  static const String energetic = 'Energetic';
  static const String emotional = 'Emotional';
  static const String focus = 'Focus';
  static const String devotional = 'Devotional';
  static const String unclassified = 'Unclassified';

  static const List<String> all = [
    happy,
    sad,
    romantic,
    calm,
    energetic,
    emotional,
    focus,
    devotional,
    unclassified,
  ];
}

/// Single filter criteria for a smart playlist.
class SmartRule {
  final String field; // 'language' | 'mood' | 'genre' | 'artist' | 'album' | 'play_count' | 'is_available'
  final String operator; // 'equals' | 'contains' | 'greater_than' | 'is_true' | 'is_false'
  final dynamic value;

  const SmartRule({
    required this.field,
    required this.operator,
    required this.value,
  });

  factory SmartRule.fromJson(Map<String, dynamic> json) {
    return SmartRule(
      field: json['field'] ?? '',
      operator: json['operator'] ?? 'equals',
      value: json['value'],
    );
  }

  Map<String, dynamic> toJson() => {
        'field': field,
        'operator': operator,
        'value': value,
      };

  /// Local client-side evaluation of rule against a single Song instance.
  bool matches(Song song) {
    final op = operator.toLowerCase();
    final f = field.toLowerCase();

    if (f == 'language') {
      final target = value?.toString().toLowerCase().trim() ?? '';
      final songLang = song.language?.toLowerCase().trim() ?? '';
      final secLang = song.secondaryLanguages?.toLowerCase().trim() ?? '';

      if (target == 'unknown' || target == 'unknown / other' || target.isEmpty) {
        return songLang.isEmpty || songLang == 'unknown' || songLang == 'unknown / other';
      }

      if (op == 'equals') {
        return songLang == target || secLang.contains(target);
      } else if (op == 'contains') {
        return songLang.contains(target) || secLang.contains(target);
      }
      return false;
    }

    if (f == 'mood') {
      final target = value?.toString().toLowerCase().trim() ?? '';
      if (target == 'unclassified') {
        return song.moods.isEmpty;
      }
      return song.moods.any((m) => m.toLowerCase().contains(target));
    }

    if (f == 'genre') {
      final target = value?.toString().toLowerCase().trim() ?? '';
      return song.genres.any((g) => g.toLowerCase().contains(target));
    }

    if (f == 'artist') {
      final target = value?.toString().toLowerCase().trim() ?? '';
      return song.artist.toLowerCase().contains(target);
    }

    if (f == 'album') {
      final target = value?.toString().toLowerCase().trim() ?? '';
      return song.album.toLowerCase().contains(target);
    }

    if (f == 'play_count') {
      final targetVal = int.tryParse(value.toString()) ?? 0;
      if (op == 'greater_than') {
        return song.playCount > targetVal;
      } else if (op == 'equals') {
        return song.playCount == targetVal;
      }
      return false;
    }

    if (f == 'is_available') {
      final targetBool = value == true || value.toString().toLowerCase() == 'true';
      return song.isAvailable == targetBool;
    }

    return true;
  }
}

/// Dynamic rule-based smart collection definition.
class SmartPlaylist {
  final String id;
  final String name;
  final String description;
  final String logicalOperator; // 'AND' | 'OR'
  final List<SmartRule> rules;
  final bool isSystem;

  const SmartPlaylist({
    required this.id,
    required this.name,
    required this.description,
    this.logicalOperator = 'AND',
    required this.rules,
    this.isSystem = false,
  });

  factory SmartPlaylist.fromJson(Map<String, dynamic> json) {
    final rulesList = (json['rules'] as List<dynamic>?)
            ?.map((r) => SmartRule.fromJson(Map<String, dynamic>.from(r)))
            .toList() ??
        [];
    return SmartPlaylist(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      logicalOperator: json['logical_operator'] ?? json['operator'] ?? 'AND',
      rules: rulesList,
      isSystem: json['is_system'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'operator': logicalOperator,
        'rules': rules.map((r) => r.toJson()).toList(),
        'is_system': isSystem,
      };

  /// Evaluates all rules against a song locally.
  bool matches(Song song) {
    if (rules.isEmpty) return true;
    if (logicalOperator.toUpperCase() == 'OR') {
      return rules.any((rule) => rule.matches(song));
    }
    return rules.every((rule) => rule.matches(song));
  }

  /// Filters a list of songs using this smart playlist's rules.
  List<Song> filter(List<Song> allSongs) {
    return allSongs.where(matches).toList();
  }

  /// Predefined system collections
  static final List<SmartPlaylist> systemPresets = [
    const SmartPlaylist(
      id: 'sp_malayalam',
      name: 'Malayalam Songs',
      description: 'All songs classified as Malayalam',
      rules: [SmartRule(field: 'language', operator: 'equals', value: 'Malayalam')],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_tamil',
      name: 'Tamil Songs',
      description: 'All songs classified as Tamil',
      rules: [SmartRule(field: 'language', operator: 'equals', value: 'Tamil')],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_hindi',
      name: 'Hindi Songs',
      description: 'All songs classified as Hindi',
      rules: [SmartRule(field: 'language', operator: 'equals', value: 'Hindi')],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_english',
      name: 'English Songs',
      description: 'All songs classified as English',
      rules: [SmartRule(field: 'language', operator: 'equals', value: 'English')],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_romantic',
      name: 'Romantic Songs',
      description: 'Songs tagged with Romantic mood',
      rules: [SmartRule(field: 'mood', operator: 'contains', value: 'Romantic')],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_calm',
      name: 'Calm Songs',
      description: 'Songs tagged with Calm mood',
      rules: [SmartRule(field: 'mood', operator: 'contains', value: 'Calm')],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_malayalam_romantic',
      name: 'Malayalam Romantic',
      description: 'Romantic tracks in Malayalam',
      logicalOperator: 'AND',
      rules: [
        SmartRule(field: 'language', operator: 'equals', value: 'Malayalam'),
        SmartRule(field: 'mood', operator: 'contains', value: 'Romantic'),
      ],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_tamil_energetic',
      name: 'Tamil Energetic',
      description: 'High-energy Tamil tracks',
      logicalOperator: 'AND',
      rules: [
        SmartRule(field: 'language', operator: 'equals', value: 'Tamil'),
        SmartRule(field: 'mood', operator: 'contains', value: 'Energetic'),
      ],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_hindi_calm',
      name: 'Hindi Calm',
      description: 'Peaceful Hindi tracks',
      logicalOperator: 'AND',
      rules: [
        SmartRule(field: 'language', operator: 'equals', value: 'Hindi'),
        SmartRule(field: 'mood', operator: 'contains', value: 'Calm'),
      ],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_english_focus',
      name: 'English Focus',
      description: 'Focus and ambient tracks in English',
      logicalOperator: 'AND',
      rules: [
        SmartRule(field: 'language', operator: 'equals', value: 'English'),
        SmartRule(field: 'mood', operator: 'contains', value: 'Focus'),
      ],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_most_played',
      name: 'Most Played',
      description: 'Frequently listened tracks',
      rules: [SmartRule(field: 'play_count', operator: 'greater_than', value: 0)],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_unclassified',
      name: 'Unclassified Songs',
      description: 'Songs without verified language or mood assignments',
      logicalOperator: 'OR',
      rules: [
        SmartRule(field: 'language', operator: 'equals', value: 'Unknown / Other'),
        SmartRule(field: 'mood', operator: 'equals', value: 'Unclassified'),
      ],
      isSystem: true,
    ),
    const SmartPlaylist(
      id: 'sp_missing',
      name: 'Missing Files',
      description: 'Songs whose physical files are missing or moved',
      rules: [SmartRule(field: 'is_available', operator: 'equals', value: false)],
      isSystem: true,
    ),
  ];
}
