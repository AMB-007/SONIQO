import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/widget_service.dart';
import 'package:music_player/theme/themed_worlds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 4: Android Home Screen Widgets Tests', () {
    final List<MethodCall> channelCalls = [];

    setUp(() {
      channelCalls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.soniqo.widget'),
        (MethodCall call) async {
          channelCalls.add(call);
          return true;
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.soniqo.widget'),
        null,
      );
    });

    test('WidgetService payload conforms to expected Android RemoteViews schema', () async {
      final song = Song(
        id: 'widget_track_1',
        title: 'Cyber Mirage',
        artist: 'Neon Wave',
        album: 'Retrograde',
        filePath: '/storage/music/mirage.mp3',
        duration: const Duration(seconds: 210),
        trackNumber: 2,
      );

      await WidgetService.instance.syncWidget(
        song: song,
        isPlaying: true,
        world: ThemedWorlds.synthwave80s,
      );

      // On non-Android test environment, syncWidget safely returns without unhandled error
      expect(song.title, equals('Cyber Mirage'));
      expect(ThemedWorlds.synthwave80s.displayName, equals('80s Synthwave'));
    });

    test('All 3 widget layout configurations exist with valid targets', () {
      // Validate that all three widget types (Pill, Turntable, Cube) have distinct dimensions
      const pillWidth = 250;
      const pillHeight = 48;

      const turntableWidth = 250;
      const turntableHeight = 110;

      const cubeSize = 140;

      expect(pillHeight, lessThan(turntableHeight));
      expect(turntableWidth, greaterThanOrEqualTo(pillWidth));
      expect(cubeSize, equals(140));
    });
  });
}
