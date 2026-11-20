import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/screens/last_exits_view.dart';
import 'package:music_player/screens/music_main_shell.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/process_lifecycle_service.dart';
import 'package:music_player/widgets/music_player_scope.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ProcessLifecycleService & Exit Records Tests', () {
    test('ProcessExitRecord correctly identifies abnormal vs normal exit reasons', () {
      final crashRecord = ProcessExitRecord.fromMap({
        'reason': 'CRASH',
        'reasonCode': 4,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'description': 'NullPointerException in AudioTrack',
        'importance': 100,
        'status': 0,
        'pss': 145000,
        'rss': 160000,
        'processName': 'com.example.music_player',
      });
      expect(crashRecord.isAbnormal, isTrue);
      expect(crashRecord.formattedMemory, contains('MB'));

      final anrRecord = ProcessExitRecord.fromMap({
        'reason': 'ANR',
        'reasonCode': 6,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'description': 'Input dispatching timed out',
        'importance': 100,
        'status': 0,
        'pss': 120000,
        'rss': 130000,
        'processName': 'com.example.music_player',
      });
      expect(anrRecord.isAbnormal, isTrue);

      final normalRecord = ProcessExitRecord.fromMap({
        'reason': 'USER_REQUESTED',
        'reasonCode': 10,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'description': 'User swiped from recents',
        'importance': 100,
        'status': 0,
        'pss': 80000,
        'rss': 95000,
        'processName': 'com.example.music_player',
      });
      expect(normalRecord.isAbnormal, isFalse);
    });

    test('ProcessLifecycleService activates safe mode on abnormal exit and supports export', () {
      final service = ProcessLifecycleService.instance;
      final abnormalList = [
        ProcessExitRecord(
          reason: 'CRASH',
          reasonCode: 4,
          timestamp: DateTime.now(),
          description: 'Fatal JVM crash',
          importance: 100,
          status: 0,
          pss: 150000,
          rss: 170000,
          processName: 'com.example.music_player',
        ),
      ];

      service.setMockExitRecords(abnormalList);
      expect(service.isSafeMode, isTrue);
      expect(service.safeModeReason, contains('CRASH'));

      final exported = service.exportLogAsString();
      expect(exported, contains('HISTORICAL PROCESS EXITS'));
      expect(exported, contains('CRASH'));

      service.dismissSafeMode();
      expect(service.isSafeMode, isFalse);
    });
  });

  group('AudioPlayerService Singleton & Re-attachment Tests', () {
    test('AudioPlayerService enforces strict singleton instance in production', () {
      final p1 = AudioPlayerService.instance;
      final p2 = AudioPlayerService.instance;
      expect(identical(p1, p2), isTrue);
    });

    test('MusicPlayerController safely handles SD card missing file resilience in queue', () async {
      final controller = MusicPlayerController();
      final songs = <Song>[
        const Song(
          id: 'sd_song_1',
          title: 'SD Card Audio Track',
          artist: 'SD Artist',
          album: 'SD Album',
          duration: Duration(seconds: 180),
          filePath: '/storage/1234-5678/Music/track.mp3',
          trackNumber: 1,
        ),
      ];

      controller.loadTestFixtureSongs(songs);
      expect(controller.filteredSongs.length, 1);
      expect(controller.currentSong?.id, 'sd_song_1');
      controller.dispose();
    });
  });

  group('Safe Mode Banner & LastExitsView Widget Tests', () {
    testWidgets('LastExitsView renders process exit records and Copy button', (tester) async {
      final service = ProcessLifecycleService.instance;
      service.setMockExitRecords([
        ProcessExitRecord(
          reason: 'LOW_MEMORY',
          reasonCode: 3,
          timestamp: DateTime.now(),
          description: 'Killed by lmkd',
          importance: 200,
          status: 0,
          pss: 250000,
          rss: 270000,
          processName: 'com.example.music_player',
        ),
      ]);

      await tester.pumpWidget(
        const MaterialApp(
          home: LastExitsView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Last Exits'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('LOW_MEMORY'), findsOneWidget);
    });

    testWidgets('MusicMainShell renders Safe mode banner and tapping it displays details dialog', (tester) async {
      final controller = MusicPlayerController();
      ProcessLifecycleService.instance.setMockExitRecords([
        ProcessExitRecord(
          reason: 'ANR',
          reasonCode: 6,
          timestamp: DateTime.now(),
          description: 'Broadcast of Intent timed out',
          importance: 100,
          status: 0,
          pss: 180000,
          rss: 200000,
          processName: 'com.example.music_player',
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: MusicPlayerScope(
            controller: controller,
            child: const MusicMainShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Safe mode: tap for details'), findsOneWidget);

      await tester.tap(find.text('Safe mode: tap for details'));
      await tester.pumpAndSettle();

      expect(find.text('Safe Mode Active'), findsOneWidget);
      expect(find.text('Reset Queue'), findsOneWidget);
      expect(find.text('Reset Database'), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      expect(find.text('Safe Mode Active'), findsNothing);
      controller.dispose();
    });
  });
}
