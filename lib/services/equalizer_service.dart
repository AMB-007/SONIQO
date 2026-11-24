import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'local_database_service.dart';

enum EqBandMode { five, ten }

enum AudioOutputProfile { speaker, wired, bluetooth }

/// Representation of an equalizer frequency band with center frequency in Hz
/// and current gain level in decibels (dB).
class EqBand {
  final int index;
  final int centerFreqHz;
  double gainDb; // Typically -15.0 dB to +15.0 dB

  EqBand({
    required this.index,
    required this.centerFreqHz,
    this.gainDb = 0.0,
  });

  String get formattedFreq {
    if (centerFreqHz >= 1000) {
      final khz = centerFreqHz / 1000;
      return khz == khz.roundToDouble() ? '${khz.toInt()} kHz' : '${khz.toStringAsFixed(1)} kHz';
    }
    return '$centerFreqHz Hz';
  }

  String get displayFrequency => formattedFreq;

  Map<String, dynamic> toJson() => {
        'index': index,
        'centerFreqHz': centerFreqHz,
        'gainDb': gainDb,
      };

  factory EqBand.fromJson(Map<String, dynamic> json) => EqBand(
        index: json['index'] as int,
        centerFreqHz: json['centerFreqHz'] as int,
        gainDb: (json['gainDb'] as num).toDouble(),
      );
}

/// Equalizer preset configuration.
class EqPreset {
  final String id;
  final String name;
  final String description;
  final String category; // 'genre', 'vocal', 'bassTreble', 'profile', 'custom'
  final bool isBuiltIn;
  final List<double> gains; // dB gains for each band
  final double bassBoost; // 0.0 to 1.0

  const EqPreset({
    required this.id,
    required this.name,
    this.description = '',
    this.category = 'profile',
    this.isBuiltIn = true,
    required this.gains,
    this.bassBoost = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'category': category,
        'isBuiltIn': isBuiltIn,
        'gains': gains,
        'bassBoost': bassBoost,
      };

  factory EqPreset.fromJson(Map<String, dynamic> json) => EqPreset(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
        category: json['category'] as String? ?? 'profile',
        isBuiltIn: json['isBuiltIn'] as bool? ?? false,
        gains: (json['gains'] as List).map((e) => (e as num).toDouble()).toList(),
        bassBoost: (json['bassBoost'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Production equalizer service interfacing with native Android hardware audio effects
/// and maintaining full offline preset persistence.
class EqualizerService extends ChangeNotifier {
  static final EqualizerService instance = EqualizerService._internal();

  EqualizerService._internal() {
    _initDefaultBands();
    _loadPersistedState();
  }

  factory EqualizerService() => instance;

  /// Allows unit and widget tests to disable database persistence to eliminate
  /// asynchronous locks during FakeAsync test runs.
  bool enablePersistence = true;

  static const MethodChannel _channel = MethodChannel('com.soniqo.equalizer');

  bool _isEnabled = true;
  bool _isNativeSupported = false;
  bool _virtualizerSupported = false;
  bool _reverbSupported = false;
  bool _spatialEnabled = false;
  double _virtualizerStrength = 0.0;
  String _reverbPreset = 'Off';
  int? _attachedSessionId;
  double _preampDb = 0.0;
  double _bassBoost = 0.0;
  String _activePresetName = 'Flat';
  EqBandMode _bandMode = EqBandMode.ten;
  AudioOutputProfile _currentProfile = AudioOutputProfile.speaker;
  final Map<String, Map<String, dynamic>> _savedProfileStates = {};
  bool _isAbComparing = false;
  List<double>? _abSavedGains;
  double? _abSavedBassBoost;
  double? _abSavedPreamp;

  static const List<String> reverbPresets = ['Off', 'Studio', 'Jazz Cellar', 'Concert Hall', 'Arena'];

  List<EqBand> _bands = [];
  final List<EqPreset> _customPresets = [];
  final Set<String> _favoritePresetNames = {};
  final List<String> _recentPresetNames = [];
  final List<int> _nativeBandCenterFreqs = [];
  final List<int> _nativeBandIndices = [];

  // Standard 10-band target center frequencies (in Hz)
  static const List<int> defaultFrequencies = [
    31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000
  ];

  // Built-in presets with scientifically tailored curves for standard audio playback
  static const List<EqPreset> builtInPresets = [
    EqPreset(id: 'flat', name: 'Flat', description: 'No frequency adjustment', category: 'profile', gains: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
    EqPreset(id: 'pop', name: 'Pop', description: 'Balanced, bright pop sound', category: 'genre', gains: [-1.5, 1.0, 3.0, 4.0, 4.5, 3.5, 1.5, 0, -1.0, -1.5]),
    EqPreset(id: 'rock', name: 'Rock', description: 'Strong guitars and drums', category: 'genre', gains: [5.0, 4.0, 3.0, 1.0, -0.5, -0.5, 1.5, 3.0, 4.5, 5.0]),
    EqPreset(id: 'jazz', name: 'Jazz', description: 'Smooth instruments and vocals', category: 'genre', gains: [3.0, 2.5, 1.0, 1.5, -1.5, -1.5, 0, 1.5, 3.0, 3.5]),
    EqPreset(id: 'classical', name: 'Classical', description: 'Natural instrument detail', category: 'genre', gains: [4.0, 3.5, 3.0, 2.5, -1.0, -1.0, 0, 2.0, 3.0, 3.5]),
    EqPreset(id: 'acoustic', name: 'Acoustic', description: 'Natural acoustic instruments', category: 'genre', gains: [3.5, 3.0, 2.0, 1.0, 1.5, 2.0, 3.0, 3.5, 2.5, 1.5]),
    EqPreset(id: 'vocal', name: 'Vocal', description: 'Brings vocals forward', category: 'vocal', gains: [-2.0, -1.0, 0.5, 2.0, 3.5, 3.5, 2.5, 1.0, 0, -1.0]),
    EqPreset(id: 'vocal_clarity', name: 'Vocal Clarity', description: 'Improves voice definition', category: 'vocal', gains: [-3.0, -2.0, -0.5, 1.0, 3.0, 4.5, 4.0, 2.5, 0.5, -0.5]),
    EqPreset(id: 'vocal_presence', name: 'Vocal Presence', description: 'Emphasizes vocal presence', category: 'vocal', gains: [-2.0, -1.5, 0.0, 1.5, 2.5, 4.0, 5.0, 3.5, 1.5, 0.0]),
    EqPreset(id: 'speech_podcast', name: 'Speech & Podcast', description: 'Makes spoken words clearer', category: 'vocal', gains: [-4.0, -3.0, -1.0, 2.0, 4.0, 4.0, 3.0, 1.5, -1.0, -3.0]),
    EqPreset(id: 'audiobook', name: 'Audiobook', description: 'Speech-focused listening', category: 'vocal', gains: [-4.5, -3.5, -1.5, 2.5, 3.5, 3.5, 2.0, 0.5, -2.0, -4.0]),
    EqPreset(id: 'bass_boost', name: 'Bass Boost', description: 'Enhanced low frequencies', category: 'bassTreble', gains: [6.0, 5.5, 4.0, 2.5, 1.0, 0, 0, 0, 0.5, 1.0], bassBoost: 0.6),
    EqPreset(id: 'deep_bass', name: 'Deep Bass', description: 'Stronger sub-bass', category: 'bassTreble', gains: [8.0, 7.0, 4.5, 2.0, 0.0, -0.5, -0.5, 0.0, 0.0, 0.0], bassBoost: 0.8),
    EqPreset(id: 'electronic', name: 'Electronic', description: 'Deep bass and crisp highs', category: 'genre', gains: [5.5, 5.0, 2.0, 0, -1.5, 2.0, 1.0, 2.5, 4.5, 5.0], bassBoost: 0.4),
    EqPreset(id: 'dance', name: 'Dance', description: 'Energetic bass and treble', category: 'genre', gains: [6.0, 5.0, 2.5, 0.5, -1.0, 1.5, 3.0, 4.5, 4.0, 3.0], bassBoost: 0.5),
    EqPreset(id: 'hip_hop', name: 'Hip-Hop', description: 'Strong bass and punch', category: 'genre', gains: [6.5, 6.0, 3.5, 1.5, -0.5, 0.5, 1.5, 2.5, 3.5, 3.0], bassBoost: 0.6),
    EqPreset(id: 'r_and_b', name: 'R&B', description: 'Warm bass and smooth vocals', category: 'genre', gains: [4.5, 5.0, 3.0, 1.5, 0.5, 1.0, 2.0, 3.0, 3.5, 3.0], bassBoost: 0.4),
    EqPreset(id: 'warm', name: 'Warm', description: 'Richer, softer sound', category: 'profile', gains: [3.5, 3.5, 3.0, 2.0, 1.0, 0.5, -0.5, -1.5, -2.5, -3.5]),
    EqPreset(id: 'bright', name: 'Bright', description: 'More high-frequency detail', category: 'bassTreble', gains: [-2.0, -1.5, -1.0, 0.0, 0.5, 1.5, 3.0, 4.5, 5.5, 6.0]),
    EqPreset(id: 'soft', name: 'Soft', description: 'Reduced harshness', category: 'profile', gains: [1.0, 1.5, 2.0, 1.5, 1.0, 0.0, -1.0, -2.0, -3.0, -4.0]),
    EqPreset(id: 'treble_boost', name: 'Treble Boost', description: 'Enhanced high frequencies', category: 'bassTreble', gains: [0, 0, 0, 0, 0.5, 1.5, 3.0, 5.0, 6.0, 6.5]),
    EqPreset(id: 'loudness', name: 'Loudness', description: 'Perceived fullness at lower volume', category: 'profile', gains: [5.0, 4.0, 2.0, 0.5, -0.5, -0.5, 0.5, 2.5, 4.5, 5.5], bassBoost: 0.3),
    EqPreset(id: 'night_mode', name: 'Night Mode', description: 'More restrained listening', category: 'profile', gains: [-4.0, -3.0, -1.5, -0.5, 0.5, 1.0, 0.5, -1.0, -2.5, -4.0]),
    EqPreset(id: 'gaming', name: 'Gaming', description: 'Greater sound detail', category: 'profile', gains: [4.5, 3.5, 1.0, -1.0, -0.5, 1.5, 3.5, 5.0, 4.0, 3.0], bassBoost: 0.4),
    EqPreset(id: 'movie', name: 'Movie', description: 'Cinematic dynamic range', category: 'profile', gains: [5.5, 4.5, 2.0, 0.5, 0.0, 1.5, 2.5, 3.5, 4.0, 4.5], bassBoost: 0.5),
  ];

  void _initDefaultBands() {
    _bands = defaultFrequencies.asMap().entries.map((e) {
      return EqBand(index: e.key, centerFreqHz: e.value, gainDb: 0.0);
    }).toList();
  }

  // Getters
  bool get isEnabled => _isEnabled;
  bool get isNativeSupported => _isNativeSupported;
  bool get virtualizerSupported => _virtualizerSupported;
  bool get reverbSupported => _reverbSupported;
  bool get isSpatialSupported => _virtualizerSupported || _reverbSupported;
  bool get spatialEnabled => _spatialEnabled;
  double get virtualizerStrength => _virtualizerStrength;
  String get reverbPreset => _reverbPreset;
  double get preampDb => _preampDb;
  double get bassBoost => _bassBoost;
  String get activePresetName => _activePresetName;
  EqBandMode get bandMode => _bandMode;
  AudioOutputProfile get currentProfile => _currentProfile;
  bool get isAbComparing => _isAbComparing;

  List<EqBand> get bands => List.unmodifiable(_bands);

  /// Returns either the 5 consolidated bands or the 10 studio bands depending on [bandMode].
  List<EqBand> get activeBands {
    if (_bandMode == EqBandMode.five) {
      if (_bands.length < 10) return _bands;
      return [
        EqBand(index: 0, centerFreqHz: 60, gainDb: (_bands[0].gainDb + _bands[1].gainDb) / 2),
        EqBand(index: 1, centerFreqHz: 250, gainDb: (_bands[2].gainDb + _bands[3].gainDb) / 2),
        EqBand(index: 2, centerFreqHz: 1000, gainDb: (_bands[4].gainDb + _bands[5].gainDb) / 2),
        EqBand(index: 3, centerFreqHz: 4000, gainDb: (_bands[6].gainDb + _bands[7].gainDb) / 2),
        EqBand(index: 4, centerFreqHz: 16000, gainDb: (_bands[8].gainDb + _bands[9].gainDb) / 2),
      ];
    }
    return List.unmodifiable(_bands);
  }
  List<EqPreset> get allPresets => [...builtInPresets, ..._customPresets];
  List<EqPreset> get presets => allPresets;
  List<EqPreset> get customPresets => List.unmodifiable(_customPresets);
  Set<String> get favoritePresetNames => Set.unmodifiable(_favoritePresetNames);
  List<String> get recentPresetNames => List.unmodifiable(_recentPresetNames);

  void toggleFavoritePreset(String name) {
    if (_favoritePresetNames.contains(name)) {
      _favoritePresetNames.remove(name);
    } else {
      _favoritePresetNames.add(name);
    }
    notifyListeners();
    unawaited(_persistState());
  }

  Future<void> renameCustomPreset(String id, String newName) async {
    final clean = newName.trim();
    if (clean.isEmpty) return;
    final idx = _customPresets.indexWhere((p) => p.id == id);
    if (idx >= 0) {
      final old = _customPresets[idx];
      _customPresets[idx] = EqPreset(
        id: old.id,
        name: clean,
        description: old.description,
        category: old.category,
        isBuiltIn: false,
        gains: old.gains,
        bassBoost: old.bassBoost,
      );
      if (_activePresetName.toLowerCase() == old.name.toLowerCase()) {
        _activePresetName = clean;
      }
      notifyListeners();
      await _persistState();
    }
  }

  EqPreset get currentPreset => allPresets.firstWhere(
        (p) => p.name.toLowerCase() == _activePresetName.toLowerCase(),
        orElse: () => EqPreset(
          id: 'custom',
          name: _activePresetName,
          gains: _bands.map((b) => b.gainDb).toList(),
          bassBoost: _bassBoost,
        ),
      );

  bool get isHardwareAttached => _isNativeSupported && _attachedSessionId != null;
  int? get activeSessionId => _attachedSessionId;

  Future<void> reset() => resetToFlat();
  Future<void> applyPreset(EqPreset preset) => selectPreset(preset.name);

  /// Attaches to Android native hardware audio session.
  Future<void> attachSession(int sessionId) async {
    if (!kIsWeb && Platform.isAndroid && sessionId > 0) {
      if (_attachedSessionId == sessionId && _isNativeSupported) return;
      _attachedSessionId = sessionId;
      try {
        final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('attachEqualizer', {
          'audioSessionId': sessionId,
        });

        if (res != null && res['supported'] == true) {
          _isNativeSupported = true;
          _virtualizerSupported = res['virtualizerSupported'] == true;
          _reverbSupported = res['reverbSupported'] == true;
          final nativeBands = (res['bands'] as List<dynamic>?) ?? [];
          if (nativeBands.isNotEmpty) {
            // Record hardware band properties without shrinking the 10 studio UI bands
            _nativeBandIndices.clear();
            _nativeBandCenterFreqs.clear();
            for (final b in nativeBands) {
              final idx = (b['band'] as num).toInt();
              final freqHz = ((b['centerFreq'] as num).toInt() / 1000).round();
              _nativeBandIndices.add(idx);
              _nativeBandCenterFreqs.add(freqHz);
            }
          }

          // Apply current state to hardware
          await _channel.invokeMethod('setEnabled', {'enabled': _isEnabled});
          await applyCurrentSettings();
          await _channel.invokeMethod('setSpatialEnabled', {'enabled': _spatialEnabled});
          await _channel.invokeMethod('setVirtualizerStrength', {'strength': (_virtualizerStrength * 1000).toInt()});
          await _channel.invokeMethod('setReverbPreset', {'preset': _reverbPreset});
        }
      } catch (e) {
        debugPrint('[EqualizerService] Native attach warning: $e');
        _isNativeSupported = false;
      }
      notifyListeners();
    }
  }

  Future<void> setEnabled(bool enabled) async {
    _isEnabled = enabled;
    notifyListeners();

    if (_isNativeSupported) {
      try {
        await _channel.invokeMethod('setEnabled', {'enabled': enabled});
      } catch (_) {}
    }
    await _persistState();
  }

  Future<void> setPreampDb(double db) async {
    _preampDb = db.clamp(-12.0, 12.0);
    notifyListeners();
    await _persistState();
  }

  Future<void> setBassBoost(double strength) async {
    _bassBoost = strength.clamp(0.0, 1.0);
    notifyListeners();

    if (_isNativeSupported) {
      try {
        // Android BassBoost strength ranges from 0 to 1000
        await _channel.invokeMethod('setBassBoost', {
          'strength': (_bassBoost * 1000).round(),
        });
      } catch (_) {}
    }
    await _persistState();
  }

  Future<void> setSpatialEnabled(bool enabled) async {
    _spatialEnabled = enabled;
    notifyListeners();
    if (_isNativeSupported) {
      try {
        await _channel.invokeMethod('setSpatialEnabled', {'enabled': enabled});
      } catch (_) {}
    }
    await _persistState();
  }

  Future<void> setVirtualizerStrength(double strength) async {
    _virtualizerStrength = strength.clamp(0.0, 1.0);
    notifyListeners();
    if (_isNativeSupported) {
      try {
        await _channel.invokeMethod('setVirtualizerStrength', {
          'strength': (_virtualizerStrength * 1000).round(),
        });
      } catch (_) {}
    }
    await _persistState();
  }

  Future<void> setReverbPreset(String preset) async {
    _reverbPreset = preset;
    notifyListeners();
    if (_isNativeSupported) {
      try {
        await _channel.invokeMethod('setReverbPreset', {'preset': preset});
      } catch (_) {}
    }
    await _persistState();
  }

  Future<void> setBandMode(EqBandMode mode) async {
    _bandMode = mode;
    notifyListeners();
    await _persistState();
  }

  Future<void> setFiveBandGain(int fiveBandIndex, double gainDb) async {
    final clamped = gainDb.clamp(-15.0, 15.0);
    final idxA = fiveBandIndex * 2;
    final idxB = idxA + 1;
    if (idxA < _bands.length) _bands[idxA].gainDb = clamped;
    if (idxB < _bands.length) _bands[idxB].gainDb = clamped;
    _activePresetName = 'Custom';
    notifyListeners();
    if (_isNativeSupported) {
      await applyCurrentSettings();
    }
    await _persistState();
  }

  Future<void> setOutputProfile(AudioOutputProfile profile) async {
    if (_currentProfile == profile) return;
    _savedProfileStates[_currentProfile.name] = {
      'gains': _bands.map((b) => b.gainDb).toList(),
      'bassBoost': _bassBoost,
      'preampDb': _preampDb,
      'activePresetName': _activePresetName,
      'bandMode': _bandMode.name,
    };

    _currentProfile = profile;
    final saved = _savedProfileStates[profile.name];
    if (saved != null) {
      if (saved['gains'] is List) {
        final gains = (saved['gains'] as List).map((g) => (g as num).toDouble()).toList();
        for (int i = 0; i < _bands.length && i < gains.length; i++) {
          _bands[i].gainDb = gains[i];
        }
      }
      _bassBoost = (saved['bassBoost'] as num?)?.toDouble() ?? 0.0;
      _preampDb = (saved['preampDb'] as num?)?.toDouble() ?? 0.0;
      _activePresetName = saved['activePresetName'] as String? ?? 'Flat';
      if (saved['bandMode'] != null) {
        _bandMode = EqBandMode.values.firstWhere(
          (m) => m.name == saved['bandMode'],
          orElse: () => EqBandMode.ten,
        );
      }
    }
    notifyListeners();
    if (_isNativeSupported) {
      await applyCurrentSettings();
    }
    await _persistState();
  }

  Future<void> toggleAbCompare() async {
    if (!_isAbComparing) {
      _abSavedGains = _bands.map((b) => b.gainDb).toList();
      _abSavedBassBoost = _bassBoost;
      _abSavedPreamp = _preampDb;
      for (final b in _bands) {
        b.gainDb = 0.0;
      }
      _bassBoost = 0.0;
      _preampDb = 0.0;
      _isAbComparing = true;
      notifyListeners();
      if (_isNativeSupported) {
        await applyCurrentSettings();
      }
    } else {
      if (_abSavedGains != null) {
        for (int i = 0; i < _bands.length && i < _abSavedGains!.length; i++) {
          _bands[i].gainDb = _abSavedGains![i];
        }
      }
      _bassBoost = _abSavedBassBoost ?? 0.0;
      _preampDb = _abSavedPreamp ?? 0.0;
      _isAbComparing = false;
      notifyListeners();
      if (_isNativeSupported) {
        await applyCurrentSettings();
      }
    }
  }

  Future<void> setBandGain(int bandIndex, double gainDb) async {
    if (bandIndex >= 0 && bandIndex < _bands.length) {
      _bands[bandIndex].gainDb = gainDb.clamp(-15.0, 15.0);
      _activePresetName = 'Custom';
      notifyListeners();

      if (_isNativeSupported) {
        await applyCurrentSettings();
      }
      await _persistState();
    }
  }

  Future<void> selectPreset(String presetName) async {
    final preset = allPresets.firstWhere(
      (p) => p.name.toLowerCase() == presetName.toLowerCase(),
      orElse: () => builtInPresets.first,
    );

    _activePresetName = preset.name;
    _bassBoost = preset.bassBoost;

    _recentPresetNames.remove(preset.name);
    _recentPresetNames.insert(0, preset.name);
    if (_recentPresetNames.length > 8) {
      _recentPresetNames.removeLast();
    }

    for (int i = 0; i < _bands.length; i++) {
      if (i < preset.gains.length) {
        _bands[i].gainDb = preset.gains[i];
      } else {
        _bands[i].gainDb = 0.0;
      }
    }

    notifyListeners();
    await applyCurrentSettings();
    await _persistState();
  }

  Future<void> saveCustomPreset(String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;

    final id = 'preset_${DateTime.now().millisecondsSinceEpoch}';
    final newPreset = EqPreset(
      id: id,
      name: cleanName,
      description: 'Custom preset',
      category: 'custom',
      isBuiltIn: false,
      gains: _bands.map((b) => b.gainDb).toList(),
      bassBoost: _bassBoost,
    );

    _customPresets.removeWhere((p) => p.name.toLowerCase() == cleanName.toLowerCase());
    _customPresets.add(newPreset);
    _activePresetName = cleanName;

    notifyListeners();
    await _persistState();
  }

  Future<void> deleteCustomPreset(String id) async {
    _customPresets.removeWhere((p) => p.id == id);
    if (_activePresetName.toLowerCase() == id.toLowerCase()) {
      _activePresetName = 'Flat';
      await selectPreset('Flat');
    }
    notifyListeners();
    await _persistState();
  }

  Future<void> resetToFlat() async {
    await selectPreset('Flat');
  }

  Future<void> applyCurrentSettings() async {
    if (!_isNativeSupported) return;

    if (_nativeBandCenterFreqs.isNotEmpty) {
      for (int i = 0; i < _nativeBandCenterFreqs.length; i++) {
        final hwBandIdx = _nativeBandIndices.length > i ? _nativeBandIndices[i] : i;
        final hwFreq = _nativeBandCenterFreqs[i];
        final targetGainDb = _calculateHardwareBandGain(hwFreq);
        final mB = (targetGainDb * 100).round();
        try {
          await _channel.invokeMethod('setBandLevel', {'band': hwBandIdx, 'level': mB});
        } catch (_) {}
      }
    } else {
      for (int i = 0; i < _bands.length; i++) {
        final mB = (_bands[i].gainDb * 100).round();
        try {
          await _channel.invokeMethod('setBandLevel', {'band': i, 'level': mB});
        } catch (_) {}
      }
    }

    try {
      await _channel.invokeMethod('setBassBoost', {'strength': (_bassBoost * 1000).round()});
    } catch (_) {}
  }

  /// Interpolates the target gain for a hardware band center frequency based on the 10 UI bands.
  double _calculateHardwareBandGain(int hwFreqHz) {
    if (_bands.isEmpty) return 0.0;
    EqBand closest = _bands.first;
    double minLogDist = double.infinity;
    for (final b in _bands) {
      final dist = (math.log(b.centerFreqHz) - math.log(hwFreqHz)).abs();
      if (dist < minLogDist) {
        minLogDist = dist;
        closest = b;
      }
    }
    return closest.gainDb;
  }

  Future<void> _persistState() async {
    if (!enablePersistence) return;
    try {
      final db = LocalDatabaseService.instance;
      final stateJson = jsonEncode({
        'isEnabled': _isEnabled,
        'preampDb': _preampDb,
        'bassBoost': _bassBoost,
        'bandMode': _bandMode.name,
        'currentProfile': _currentProfile.name,
        'savedProfiles': _savedProfileStates,
        'spatialEnabled': _spatialEnabled,
        'virtualizerStrength': _virtualizerStrength,
        'reverbPreset': _reverbPreset,
        'activePresetName': _activePresetName,
        'bands': _bands.map((b) => b.toJson()).toList(),
        'customPresets': _customPresets.map((p) => p.toJson()).toList(),
        'favorites': _favoritePresetNames.toList(),
        'recentPresets': _recentPresetNames,
      });
      await db.setSetting('equalizer_state', stateJson);
    } catch (_) {}
  }

  Future<void> _loadPersistedState() async {
    if (!enablePersistence) return;
    try {
      final db = LocalDatabaseService.instance;
      final raw = await db.getSetting('equalizer_state');
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _isEnabled = data['isEnabled'] as bool? ?? true;
        _preampDb = (data['preampDb'] as num?)?.toDouble() ?? 0.0;
        _bassBoost = (data['bassBoost'] as num?)?.toDouble() ?? 0.0;
        if (data['bandMode'] != null) {
          _bandMode = EqBandMode.values.firstWhere(
            (m) => m.name == data['bandMode'],
            orElse: () => EqBandMode.ten,
          );
        }
        if (data['currentProfile'] != null) {
          _currentProfile = AudioOutputProfile.values.firstWhere(
            (p) => p.name == data['currentProfile'],
            orElse: () => AudioOutputProfile.speaker,
          );
        }
        if (data['savedProfiles'] is Map) {
          _savedProfileStates.clear();
          (data['savedProfiles'] as Map).forEach((k, v) {
            if (v is Map) {
              _savedProfileStates[k.toString()] = Map<String, dynamic>.from(v);
            }
          });
        }
        _spatialEnabled = data['spatialEnabled'] as bool? ?? false;
        _virtualizerStrength = (data['virtualizerStrength'] as num?)?.toDouble() ?? 0.0;
        _reverbPreset = data['reverbPreset'] as String? ?? 'Off';
        _activePresetName = data['activePresetName'] as String? ?? 'Flat';

        if (data['bands'] is List) {
          final loadedBands = (data['bands'] as List)
              .map((b) => EqBand.fromJson(b as Map<String, dynamic>))
              .toList();
          if (loadedBands.length == defaultFrequencies.length) {
            _bands = loadedBands;
          } else {
            // Restore saved values into the 10 bands without dropping any frequency
            for (final lb in loadedBands) {
              final idx = _bands.indexWhere((b) => (b.centerFreqHz - lb.centerFreqHz).abs() < 100);
              if (idx != -1) {
                _bands[idx].gainDb = lb.gainDb;
              }
            }
          }
        }

        if (data['customPresets'] is List) {
          _customPresets.clear();
          for (final p in data['customPresets'] as List) {
            _customPresets.add(EqPreset.fromJson(p as Map<String, dynamic>));
          }
        }

        if (data['favorites'] is List) {
          _favoritePresetNames.clear();
          for (final f in data['favorites'] as List) {
            _favoritePresetNames.add(f.toString());
          }
        }

        if (data['recentPresets'] is List) {
          _recentPresetNames.clear();
          for (final r in data['recentPresets'] as List) {
            _recentPresetNames.add(r.toString());
          }
        }
        notifyListeners();
      }
    } catch (_) {}
  }
}
