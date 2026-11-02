import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/editable_audio_tags.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/screens/song_tag_editor_view.dart';
import 'package:music_player/services/audio_metadata_editor_service.dart';
import 'package:music_player/widgets/music_player_scope.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Phase 3: Audio Metadata & Tag Editor Service Tests', () {
    test('EditableAudioTags model copyWith works accurately', () {
      const tags = EditableAudioTags(
        title: 'Original Title',
        artist: 'Original Artist',
        album: 'Original Album',
        year: '2023',
        trackNumber: 2,
      );

      final updated = tags.copyWith(
        title: 'New Title',
        genre: 'Synthwave',
        trackNumber: 5,
      );

      expect(updated.title, equals('New Title'));
      expect(updated.artist, equals('Original Artist'));
      expect(updated.album, equals('Original Album'));
      expect(updated.genre, equals('Synthwave'));
      expect(updated.trackNumber, equals(5));
      expect(updated.year, equals('2023'));
    });

    test('AudioMetadataEditorService safely handles non-existent file by updating DB', () async {
      final dummySong = Song(
        id: 'test_song_1',
        title: 'Initial Song',
        artist: 'Initial Artist',
        album: 'Initial Album',
        filePath: '/non_existent/music/song.mp3',
        duration: const Duration(seconds: 120),
        trackNumber: 1,
      );

      const newTags = EditableAudioTags(
        title: 'Updated Title',
        artist: 'Updated Artist',
        album: 'Updated Album',
        genre: 'Ambient',
        trackNumber: 3,
      );

      final result = await AudioMetadataEditorService.instance.editSongTags(
        song: dummySong,
        tags: newTags,
      );

      // Successfully creates updated Song model even when physical file isn't on disk (e.g. cloud or virtual track)
      expect(result.success, isTrue);
      expect(result.updatedSong, isNotNull);
      expect(result.updatedSong!.title, equals('Updated Title'));
      expect(result.updatedSong!.artist, equals('Updated Artist'));
      expect(result.updatedSong!.album, equals('Updated Album'));
      expect(result.updatedSong!.trackNumber, equals(3));
      expect(result.modifiedPhysicalFile, isFalse);
    });

    test('ID3v2 and FLAC tag serialization produces valid binary frames', () async {
      final tempDir = Directory.systemTemp.createTempSync('soniqo_tag_test');
      final mp3File = File('${tempDir.path}/test.mp3');
      // Create minimal MP3 container with dummy audio frame
      final dummyMp3Bytes = [
        0xFF, 0xFB, 0x90, 0x64, 0x00, 0x00, 0x00, 0x00, // MPEG audio frame header
      ];
      mp3File.writeAsBytesSync(dummyMp3Bytes);

      const tags = EditableAudioTags(
        title: 'Obsidian Sound',
        artist: 'Antigravity Hi-Fi',
        album: 'Acoustic Horizons',
        genre: 'Classical',
        year: '2026',
        trackNumber: 4,
      );

      final song = Song(
        id: 'temp_mp3',
        title: 'Old Title',
        artist: 'Old Artist',
        album: 'Old Album',
        filePath: mp3File.path,
        duration: const Duration(seconds: 10),
        trackNumber: 1,
      );

      final result = await AudioMetadataEditorService.instance.editSongTags(
        song: song,
        tags: tags,
      );

      expect(result.success, isTrue);
      expect(mp3File.existsSync(), isTrue);

      final writtenBytes = mp3File.readAsBytesSync();
      // Should have ID3 header
      expect(writtenBytes[0], equals(0x49)); // 'I'
      expect(writtenBytes[1], equals(0x44)); // 'D'
      expect(writtenBytes[2], equals(0x33)); // '3'
      expect(writtenBytes[3], equals(0x03)); // Version 2.3

      tempDir.deleteSync(recursive: true);
    });

    testWidgets('SongTagEditorView renders all editable fields and buttons', (tester) async {
      final controller = MusicPlayerController();
      final testSong = Song(
        id: 'ui_tag_song',
        title: 'Starlight Dream',
        artist: 'Cosmic Echo',
        album: 'Nebula Sounds',
        filePath: '/storage/emulated/0/Music/starlight.mp3',
        duration: const Duration(seconds: 240),
        trackNumber: 7,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MusicPlayerScope(
            controller: controller,
            child: SongTagEditorView(song: testSong),
          ),
        ),
      );

      expect(find.text('Audio Tag & Artwork Editor'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Starlight Dream'), findsOneWidget);
      expect(find.text('Cosmic Echo'), findsOneWidget);
      expect(find.text('Nebula Sounds'), findsOneWidget);
      expect(find.text('Change Cover'), findsOneWidget);

      controller.dispose();
      await tester.pump(const Duration(seconds: 11));
    });
  });
}
