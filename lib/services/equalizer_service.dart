import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'local_database_service.dart';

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
  final bool isBuiltIn;
  final List<double> gains; // dB gains for each band
  final double bassBoost; // 0.0 to 1.0

  const EqPreset({
    required this.id,
    required this.name,
    this.isBuiltIn = true,
    required this.gains,
    this.bassBoost = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isBuiltIn': isBuiltIn,
        'gains': gains,
        'bassBoost': bassBoost,
      };

  factory EqPreset.fromJson(Map<String, dynamic> json) => EqPreset(
        id: json['id'] as String,
        name: json['name'] as String,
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

  static const List<String> reverbPresets = ['Off', 'Studio', 'Jazz Cellar', 'Concert Hall', 'Arena'];

  List<EqBand> _bands = [];
  final List<EqPreset> _customPresets = [];
  final List<int> _nativeBandCenterFreqs = [];
  final List<int> _nativeBandIndices = [];

  // Standard 10-band target center frequencies (in Hz)
  static const List<int> defaultFrequencies = [
    31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000
  ];

  // Built-in presets with scientifically tailored curves for standard audio playback
  static const List<EqPreset> builtInPresets = [
    EqPreset(id: 'flat', name: 'Flat', gains: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
    EqPreset(id: 'bass_boost', name: 'Bass Boost', gains: [6.0, 5.5, 4.0, 2.5, 1.0, 0, 0, 0, 0.5, 1.0], bassBoost: 0.6),
    EqPreset(id: 'treble_boost', name: 'Treble Boost', gains: [0, 0, 0, 0, 0.5, 1.5, 3.0, 5.0, 6.0, 6.5]),
    EqPreset(id: 'vocal', name: 'Vocal', gains: [-2.0, -1.0, 0.5, 2.0, 3.5, 3.5, 2.5, 1.0, 0, -1.0]),
    EqPreset(id: 'acoustic', name: 'Acoustic', gains: [3.5, 3.0, 2.0, 1.0, 1.5, 2.0, 3.0, 3.5, 2.5, 1.5]),
    EqPreset(id: 'classical', name: 'Classical', gains: [4.0, 3.5, 3.0, 2.5, -1.0, -1.0, 0, 2.0, 3.0, 3.5]),
    EqPreset(id: 'rock', name: 'Rock', gains: [5.0, 4.0, 3.0, 1.0, -0.5, -0.5, 1.5, 3.0, 4.5, 5.0]),
    EqPreset(id: 'pop', name: 'Pop', gains: [-1.5, 1.0, 3.0, 4.0, 4.5, 3.5, 1.5, 0, -1.0, -1.5]),
    EqPreset(id: 'jazz', name: 'Jazz', gains: [3.0, 2.5, 1.0, 1.5, -1.5, -1.5, 0, 1.5, 3.0, 3.5]),
    EqPreset(id: 'electronic', name: 'Electronic', gains: [5.5, 5.0, 2.0, 0, -1.5, 2.0, 1.0, 2.5, 4.5, 5.0], bassBoost: 0.4),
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
  List<EqBand> get bands => List.unmodifiable(_bands);
  List<EqPreset> get allPresets => [...builtInPresets, ..._customPresets];
  List<EqPreset> get presets => allPresets;
  List<EqPreset> get customPresets => List.unmodifiable(_customPresets);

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
    _persistState();
  }

  Future<void> setPreampDb(double db) async {
    _preampDb = db.clamp(-12.0, 12.0);
    notifyListeners();
    _persistState();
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
    _persistState();
  }

  Future<void> setSpatialEnabled(bool enabled) async {
    _spatialEnabled = enabled;
    notifyListeners();
    if (_isNativeSupported) {
      try {
        await _channel.invokeMethod('setSpatialEnabled', {'enabled': enabled});
      } catch (_) {}
    }
    _persistState();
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
    _persistState();
  }

  Future<void> setReverbPreset(String preset) async {
    _reverbPreset = preset;
    notifyListeners();
    if (_isNativeSupported) {
      try {
        await _channel.invokeMethod('setReverbPreset', {'preset': preset});
      } catch (_) {}
    }
    _persistState();
  }

  Future<void> setBandGain(int bandIndex, double gainDb) async {
    if (bandIndex >= 0 && bandIndex < _bands.length) {
      _bands[bandIndex].gainDb = gainDb.clamp(-15.0, 15.0);
      _activePresetName = 'Custom';
      notifyListeners();

      if (_isNativeSupported) {
        await applyCurrentSettings();
      }
      _persistState();
    }
  }

  Future<void> selectPreset(String presetName) async {
    final preset = allPresets.firstWhere(
      (p) => p.name.toLowerCase() == presetName.toLowerCase(),
      orElse: () => builtInPresets.first,
    );

    _activePresetName = preset.name;
    _bassBoost = preset.bassBoost;

    for (int i = 0; i < _bands.length; i++) {
      if (i < preset.gains.length) {
        _bands[i].gainDb = preset.gains[i];
      } else {
        _bands[i].gainDb = 0.0;
      }
    }

    notifyListeners();
    await applyCurrentSettings();
    _persistState();
  }

  Future<void> saveCustomPreset(String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;

    final id = 'preset_${DateTime.now().millisecondsSinceEpoch}';
    final newPreset = EqPreset(
      id: id,
      name: cleanName,
      isBuiltIn: false,
      gains: _bands.map((b) => b.gainDb).toList(),
      bassBoost: _bassBoost,
    );

    _customPresets.removeWhere((p) => p.name.toLowerCase() == cleanName.toLowerCase());
    _customPresets.add(newPreset);
    _activePresetName = cleanName;

    notifyListeners();
    _persistState();
  }

  Future<void> deleteCustomPreset(String id) async {
    _customPresets.removeWhere((p) => p.id == id);
    if (_activePresetName.toLowerCase() == id.toLowerCase()) {
      _activePresetName = 'Flat';
      selectPreset('Flat');
    }
    notifyListeners();
    _persistState();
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
    try {
      final db = LocalDatabaseService.instance;
      final stateJson = jsonEncode({
        'isEnabled': _isEnabled,
        'preampDb': _preampDb,
        'bassBoost': _bassBoost,
        'spatialEnabled': _spatialEnabled,
        'virtualizerStrength': _virtualizerStrength,
        'reverbPreset': _reverbPreset,
        'activePresetName': _activePresetName,
        'bands': _bands.map((b) => b.toJson()).toList(),
        'customPresets': _customPresets.map((p) => p.toJson()).toList(),
      });
      await db.setSetting('equalizer_state', stateJson);
    } catch (_) {}
  }

  Future<void> _loadPersistedState() async {
    try {
      final db = LocalDatabaseService.instance;
      final raw = await db.getSetting('equalizer_state');
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _isEnabled = data['isEnabled'] as bool? ?? true;
        _preampDb = (data['preampDb'] as num?)?.toDouble() ?? 0.0;
        _bassBoost = (data['bassBoost'] as num?)?.toDouble() ?? 0.0;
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
        notifyListeners();
      }
    } catch (_) {}
  }
}
