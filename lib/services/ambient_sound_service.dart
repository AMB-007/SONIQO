import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'procedural_sound_generator.dart';

enum AmbientType {
  rain,
  campfire,
  coffeeShop,
  waves,
  binauralTone,
}

/// Manages multi-channel offline ambient soundscape mixing and binaural focus generation.
/// Runs concurrently alongside primary music playback without stealing audio focus.
class AmbientSoundService extends ChangeNotifier {
  static final AmbientSoundService instance = AmbientSoundService._();
  AmbientSoundService._();

  final Map<AmbientType, AudioPlayer> _players = {};
  final Map<AmbientType, String> _cachedFilePaths = {};

  double _rainVolume = 0.0;
  double _campfireVolume = 0.0;
  double _coffeeShopVolume = 0.0;
  double _wavesVolume = 0.0;
  double _toneVolume = 0.0;

  double _baseFrequency = 216.0; // Standard calming carrier frequency
  double _binauralOffset = 6.0; // 6 Hz Theta/Focus offset
  double _masterVolume = 1.0;
  bool _isMuted = false;

  // Getters
  double get rainVolume => _rainVolume;
  double get campfireVolume => _campfireVolume;
  double get coffeeShopVolume => _coffeeShopVolume;
  double get wavesVolume => _wavesVolume;
  double get toneVolume => _toneVolume;
  double get baseFrequency => _baseFrequency;
  double get binauralOffset => _binauralOffset;
  double get masterVolume => _masterVolume;
  bool get isMuted => _isMuted;

  bool get isAnyAmbientActive =>
      !_isMuted &&
      (_rainVolume > 0 ||
          _campfireVolume > 0 ||
          _coffeeShopVolume > 0 ||
          _wavesVolume > 0 ||
          _toneVolume > 0);

  // Setters
  void setRainVolume(double vol) {
    _rainVolume = vol.clamp(0.0, 1.0);
    _syncPlayerVolume(AmbientType.rain, _rainVolume);
    notifyListeners();
  }

  void setCampfireVolume(double vol) {
    _campfireVolume = vol.clamp(0.0, 1.0);
    _syncPlayerVolume(AmbientType.campfire, _campfireVolume);
    notifyListeners();
  }

  void setCoffeeShopVolume(double vol) {
    _coffeeShopVolume = vol.clamp(0.0, 1.0);
    _syncPlayerVolume(AmbientType.coffeeShop, _coffeeShopVolume);
    notifyListeners();
  }

  void setWavesVolume(double vol) {
    _wavesVolume = vol.clamp(0.0, 1.0);
    _syncPlayerVolume(AmbientType.waves, _wavesVolume);
    notifyListeners();
  }

  void setToneVolume(double vol) {
    _toneVolume = vol.clamp(0.0, 1.0);
    _syncToneSettings();
    notifyListeners();
  }

  void setToneFrequency(double freqHz) {
    _baseFrequency = freqHz.clamp(40.0, 800.0);
    if (_toneVolume > 0) {
      _regenerateToneWav();
    }
    notifyListeners();
  }

  void setBinauralOffset(double offsetHz) {
    _binauralOffset = offsetHz.clamp(1.0, 30.0);
    if (_toneVolume > 0) {
      _regenerateToneWav();
    }
    notifyListeners();
  }

  void setMasterVolume(double vol) {
    _masterVolume = vol.clamp(0.0, 1.0);
    _syncAllVolumes();
    notifyListeners();
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    _syncAllVolumes();
    notifyListeners();
  }

  void applyPreset({
    required double rain,
    required double campfire,
    required double coffeeShop,
    required double waves,
    required double tone,
  }) {
    _rainVolume = rain;
    _campfireVolume = campfire;
    _coffeeShopVolume = coffeeShop;
    _wavesVolume = waves;
    _toneVolume = tone;
    _isMuted = false;

    _syncPlayerVolume(AmbientType.rain, _rainVolume);
    _syncPlayerVolume(AmbientType.campfire, _campfireVolume);
    _syncPlayerVolume(AmbientType.coffeeShop, _coffeeShopVolume);
    _syncPlayerVolume(AmbientType.waves, _wavesVolume);
    _syncToneSettings();

    notifyListeners();
  }

  void muteAll() {
    _rainVolume = 0.0;
    _campfireVolume = 0.0;
    _coffeeShopVolume = 0.0;
    _wavesVolume = 0.0;
    _toneVolume = 0.0;
    _syncAllVolumes();
    notifyListeners();
  }

  // =========================================================================
  // Internal Player Management & Synthesis
  // =========================================================================

  Future<void> _syncPlayerVolume(AmbientType type, double volume) async {
    final effectiveVol = _isMuted ? 0.0 : (volume * _masterVolume);

    if (effectiveVol <= 0.0) {
      _players[type]?.pause().catchError((_) {});
      return;
    }

    try {
      final player = _getOrCreatePlayer(type);
      final filePath = await _ensureWavFile(type);
      if (player.audioSource == null) {
        await player.setFilePath(filePath).catchError((_) => null);
        await player.setLoopMode(LoopMode.one).catchError((_) {});
      }
      await player.setVolume(effectiveVol).catchError((_) {});
      if (!player.playing) {
        player.play().catchError((_) {});
      }
    } catch (e) {
      debugPrint('[AmbientSoundService] Player sync notice ($type): $e');
    }
  }

  Future<void> _syncToneSettings() async {
    final effectiveVol = _isMuted ? 0.0 : (_toneVolume * _masterVolume);
    if (effectiveVol <= 0.0) {
      _players[AmbientType.binauralTone]?.pause().catchError((_) {});
      return;
    }

    await _regenerateToneWav();
    final player = _getOrCreatePlayer(AmbientType.binauralTone);
    await player.setVolume(effectiveVol).catchError((_) {});
    if (!player.playing) {
      player.play().catchError((_) {});
    }
  }

  Future<void> _regenerateToneWav() async {
    try {
      final wavBytes = ProceduralSoundGenerator.generateBinauralToneWav(
        baseFrequencyHz: _baseFrequency,
        binauralBeatOffsetHz: _binauralOffset,
      );
      final dir = await _getCacheDir();
      final path = '${dir.path}/ambient_tone_${_baseFrequency.toInt()}_${_binauralOffset.toInt()}.wav';
      await File(path).writeAsBytes(wavBytes);
      _cachedFilePaths[AmbientType.binauralTone] = path;

      final player = _getOrCreatePlayer(AmbientType.binauralTone);
      await player.setFilePath(path).catchError((_) => null);
      await player.setLoopMode(LoopMode.one).catchError((_) {});
    } catch (_) {}
  }

  void _syncAllVolumes() {
    _syncPlayerVolume(AmbientType.rain, _rainVolume);
    _syncPlayerVolume(AmbientType.campfire, _campfireVolume);
    _syncPlayerVolume(AmbientType.coffeeShop, _coffeeShopVolume);
    _syncPlayerVolume(AmbientType.waves, _wavesVolume);
    _syncToneSettings();
  }

  AudioPlayer _getOrCreatePlayer(AmbientType type) {
    if (!_players.containsKey(type)) {
      _players[type] = AudioPlayer();
    }
    return _players[type]!;
  }

  Future<String> _ensureWavFile(AmbientType type) async {
    if (_cachedFilePaths.containsKey(type) && File(_cachedFilePaths[type]!).existsSync()) {
      return _cachedFilePaths[type]!;
    }

    final dir = await _getCacheDir();
    final file = File('${dir.path}/ambient_${type.name}.wav');

    if (!file.existsSync()) {
      Uint8List bytes;
      switch (type) {
        case AmbientType.rain:
          bytes = ProceduralSoundGenerator.generateRainWav();
          break;
        case AmbientType.campfire:
          bytes = ProceduralSoundGenerator.generateCampfireWav();
          break;
        case AmbientType.coffeeShop:
          bytes = ProceduralSoundGenerator.generateCoffeeShopWav();
          break;
        case AmbientType.waves:
          bytes = ProceduralSoundGenerator.generateWavesWav();
          break;
        case AmbientType.binauralTone:
          bytes = ProceduralSoundGenerator.generateBinauralToneWav(
            baseFrequencyHz: _baseFrequency,
            binauralBeatOffsetHz: _binauralOffset,
          );
          break;
      }
      await file.writeAsBytes(bytes);
    }

    _cachedFilePaths[type] = file.path;
    return file.path;
  }

  Future<Directory> _getCacheDir() async {
    try {
      return await getTemporaryDirectory();
    } catch (_) {
      return Directory.systemTemp;
    }
  }

  @override
  void dispose() {
    for (final player in _players.values) {
      player.dispose().catchError((_) {});
    }
    _players.clear();
    super.dispose();
  }
}
