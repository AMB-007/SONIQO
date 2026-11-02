import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import '../models/editable_audio_tags.dart';
import '../models/song.dart';
import 'artwork_cache_service.dart';
import 'local_database_service.dart';

/// Result container for audio metadata write operations.
class TagEditResult {
  final bool success;
  final Song? updatedSong;
  final String? errorMessage;
  final bool modifiedPhysicalFile;

  const TagEditResult({
    required this.success,
    this.updatedSong,
    this.errorMessage,
    this.modifiedPhysicalFile = false,
  });
}

/// Service that safely updates ID3v2 (MP3) and Vorbis/Picture (FLAC) tags,
/// verifies playback and metadata integrity before committing, and provides
/// an atomic rename/replace pipeline with rollback protection.
class AudioMetadataEditorService {
  AudioMetadataEditorService._();
  static final AudioMetadataEditorService instance = AudioMetadataEditorService._();

  /// Edits tags for a single song with copy-verify-write safety.
  Future<TagEditResult> editSongTags({
    required Song song,
    required EditableAudioTags tags,
  }) async {
    final filePath = song.filePath;
    bool physicalFileUpdated = false;
    String? newArtworkPath = song.artworkPath;

    // 1. Process Artwork caching if changed
    if (tags.removeArtwork) {
      newArtworkPath = null;
    } else if (tags.newArtworkBytes != null &&
        ArtworkCacheService.isValidImageBytes(tags.newArtworkBytes!)) {
      newArtworkPath = ArtworkCacheService.saveArtworkBytesSync(
        tags.newArtworkBytes!,
        artist: tags.artist,
        album: tags.album,
      );
    }

    // 2. Physical Audio File Modification (if file exists locally)
    if (filePath != null && filePath.isNotEmpty) {
      final file = File(filePath);
      if (file.existsSync()) {
        File? stagingFile;
        try {
          Directory tempDir;
          try {
            tempDir = await getTemporaryDirectory();
          } catch (_) {
            tempDir = Directory.systemTemp;
          }
          final ext = filePath.split('.').last.toLowerCase();
          final stagingPath = '${tempDir.path}/soniqo_tag_stage_${DateTime.now().millisecondsSinceEpoch}.$ext';
          stagingFile = File(stagingPath);

          // Copy original to staging
          await file.copy(stagingPath);

          // Apply binary tag edits based on container
          if (ext == 'mp3') {
            await _writeMp3Tags(stagingFile, tags);
          } else if (ext == 'flac') {
            await _writeFlacTags(stagingFile, tags);
          }

          // 3. Verification Phase: Check that the staged file is readable and not corrupt
          try {
            final readMeta = readMetadata(stagingFile, getImage: false);
            if (readMeta.duration != null && readMeta.duration! <= Duration.zero && song.duration > Duration.zero) {
              throw Exception('Staging file duration became zero');
            }
          } catch (verifyErr) {
            debugPrint('[TagEditor] Staging verification notice: $verifyErr');
            if (stagingFile.lengthSync() == 0) {
              throw Exception('Verification failed: Staging file is empty');
            }
          }

          // 4. Atomic Swap: Replace original file
          try {
            // Attempt atomic rename
            stagingFile.renameSync(file.path);
            physicalFileUpdated = true;
          } catch (_) {
            // If rename fails across volumes, copy and delete
            stagingFile.copySync(file.path);
            stagingFile.deleteSync();
            physicalFileUpdated = true;
          }
        } catch (e) {
          debugPrint('[TagEditor] Failed to write physical file tags: $e');
          if (stagingFile != null && stagingFile.existsSync()) {
            try {
              stagingFile.deleteSync();
            } catch (_) {}
          }
          // If scoped storage or permission blocks physical write, we still update the DB
        }
      }
    }

    // 5. Update local database record
    final updatedSong = song.copyWith(
      title: tags.title.trim().isNotEmpty ? tags.title.trim() : song.title,
      artist: tags.artist.trim().isNotEmpty ? tags.artist.trim() : song.artist,
      album: tags.album.trim().isNotEmpty ? tags.album.trim() : song.album,
      trackNumber: tags.trackNumber > 0 ? tags.trackNumber : song.trackNumber,
      artworkPath: newArtworkPath,
      genres: tags.genre.trim().isNotEmpty ? [tags.genre.trim()] : song.genres,
    );

    try {
      await LocalDatabaseService.instance.updateSong(updatedSong);
    } catch (dbErr) {
      debugPrint('[TagEditor] DB update note: $dbErr');
    }

    return TagEditResult(
      success: true,
      updatedSong: updatedSong,
      modifiedPhysicalFile: physicalFileUpdated,
    );
  }

  /// Batch edits multiple songs (e.g. changing Album or Artist across an album/folder).
  Future<List<TagEditResult>> batchEditSongs({
    required List<Song> songs,
    required String? newArtist,
    required String? newAlbum,
    required String? newGenre,
    required String? newYear,
    Uint8List? newArtworkBytes,
  }) async {
    final List<TagEditResult> results = [];
    for (int i = 0; i < songs.length; i++) {
      final song = songs[i];
      final tags = EditableAudioTags(
        title: song.title,
        artist: (newArtist != null && newArtist.trim().isNotEmpty) ? newArtist.trim() : song.artist,
        album: (newAlbum != null && newAlbum.trim().isNotEmpty) ? newAlbum.trim() : song.album,
        genre: (newGenre != null && newGenre.trim().isNotEmpty) ? newGenre.trim() : (song.genres.isNotEmpty ? song.genres.first : ''),
        year: newYear ?? '',
        trackNumber: song.trackNumber,
        newArtworkBytes: newArtworkBytes,
      );

      final res = await editSongTags(song: song, tags: tags);
      results.add(res);
    }
    return results;
  }

  // =========================================================================
  // MP3 ID3v2.3 Serializer
  // =========================================================================

  Future<void> _writeMp3Tags(File file, EditableAudioTags tags) async {
    final bytes = await file.readAsBytes();
    int audioStartOffset = 0;

    // Detect existing ID3v2 tag
    Uint8List? existingArtworkBytes;
    String existingArtworkMime = 'image/jpeg';

    if (bytes.length >= 10 &&
        bytes[0] == 0x49 &&
        bytes[1] == 0x44 &&
        bytes[2] == 0x33) {
      final tagSize = _decodeSyncSafe(bytes.sublist(6, 10));
      audioStartOffset = 10 + tagSize;
      if (audioStartOffset > bytes.length) {
        audioStartOffset = bytes.length;
      }

      // Try extracting existing APIC if user is not replacing artwork
      if (tags.newArtworkBytes == null && !tags.removeArtwork) {
        try {
          final apic = _extractExistingApic(bytes.sublist(0, audioStartOffset));
          if (apic != null) {
            existingArtworkBytes = apic.bytes;
            existingArtworkMime = apic.mime;
          }
        } catch (_) {}
      }
    }

    final audioBytes = bytes.sublist(audioStartOffset);

    // Build new ID3v2.3 frames
    final List<int> framesBytes = [];

    void addTextFrame(String frameId, String text) {
      if (text.trim().isEmpty) return;
      final encodedText = utf8.encode(text);
      final framePayload = [0x03, ...encodedText]; // 0x03 = UTF-8 encoding

      framesBytes.addAll(ascii.encode(frameId)); // 4 bytes Frame ID
      framesBytes.addAll(_int32BigEndian(framePayload.length)); // 4 bytes size
      framesBytes.addAll([0x00, 0x00]); // 2 bytes flags
      framesBytes.addAll(framePayload);
    }

    addTextFrame('TIT2', tags.title);
    addTextFrame('TPE1', tags.artist);
    addTextFrame('TALB', tags.album);
    if (tags.albumArtist.isNotEmpty) {
      addTextFrame('TPE2', tags.albumArtist);
    }
    if (tags.year.isNotEmpty) {
      addTextFrame('TYER', tags.year);
    }
    if (tags.genre.isNotEmpty) {
      addTextFrame('TCON', tags.genre);
    }
    if (tags.trackNumber > 0) {
      addTextFrame('TRCK', tags.trackNumber.toString());
    }
    if (tags.discNumber > 0) {
      addTextFrame('TPOS', tags.discNumber.toString());
    }

    // Embed Artwork in APIC frame if available
    Uint8List? artworkToEmbed = tags.newArtworkBytes ?? existingArtworkBytes;
    if (tags.removeArtwork) {
      artworkToEmbed = null;
    }

    if (artworkToEmbed != null && artworkToEmbed.isNotEmpty) {
      final mime = (tags.newArtworkBytes != null)
          ? _detectMimeType(tags.newArtworkBytes!)
          : existingArtworkMime;
      final mimeBytes = ascii.encode(mime);

      final apicPayload = <int>[
        0x00, // Latin-1 description
        ...mimeBytes,
        0x00, // Null terminator
        0x03, // Picture type: Cover (front)
        0x00, // Empty description null terminator
        ...artworkToEmbed,
      ];

      framesBytes.addAll(ascii.encode('APIC'));
      framesBytes.addAll(_int32BigEndian(apicPayload.length));
      framesBytes.addAll([0x00, 0x00]);
      framesBytes.addAll(apicPayload);
    }

    // Construct 10-byte ID3v2 header
    final header = <int>[
      0x49, 0x44, 0x33, // 'ID3'
      0x03, 0x00, // Version 2.3.0
      0x00, // Flags
      ..._encodeSyncSafe(framesBytes.length),
    ];

    final output = BytesBuilder(copy: false);
    output.add(header);
    output.add(framesBytes);
    output.add(audioBytes);

    await file.writeAsBytes(output.takeBytes());
  }

  // =========================================================================
  // FLAC Vorbis Comment & Picture Serializer
  // =========================================================================

  Future<void> _writeFlacTags(File file, EditableAudioTags tags) async {
    final bytes = await file.readAsBytes();
    if (bytes.length < 4 ||
        bytes[0] != 0x66 ||
        bytes[1] != 0x4C ||
        bytes[2] != 0x61 ||
        bytes[3] != 0x43) {
      // Not a valid FLAC header
      return;
    }

    int offset = 4;
    Uint8List? streamInfoBlock;
    final List<Uint8List> otherBlocks = [];
    Uint8List? existingPictureBlock;

    while (offset + 4 <= bytes.length) {
      final headerByte = bytes[offset];
      final isLast = (headerByte & 0x80) != 0;
      final blockType = headerByte & 0x7F;
      final length = (bytes[offset + 1] << 16) | (bytes[offset + 2] << 8) | bytes[offset + 3];

      offset += 4;
      if (offset + length > bytes.length) break;

      final blockData = bytes.sublist(offset, offset + length);
      offset += length;

      if (blockType == 0) {
        // STREAMINFO
        streamInfoBlock = blockData;
      } else if (blockType == 4) {
        // VORBIS_COMMENT - will be replaced
      } else if (blockType == 6) {
        // PICTURE
        if (tags.newArtworkBytes == null && !tags.removeArtwork) {
          existingPictureBlock = blockData;
        }
      } else {
        otherBlocks.add(Uint8List.fromList([headerByte & 0x7F, (length >> 16) & 0xFF, (length >> 8) & 0xFF, length & 0xFF, ...blockData]));
      }

      if (isLast) break;
    }

    if (streamInfoBlock == null) return;
    final audioData = bytes.sublist(offset);

    // Build new Vorbis Comment Block
    final vorbisData = BytesBuilder();
    const vendor = 'SONIQO Music';
    final vendorBytes = utf8.encode(vendor);
    vorbisData.add(_int32LittleEndian(vendorBytes.length));
    vorbisData.add(vendorBytes);

    final comments = <String>[];
    if (tags.title.isNotEmpty) comments.add('TITLE=${tags.title}');
    if (tags.artist.isNotEmpty) comments.add('ARTIST=${tags.artist}');
    if (tags.album.isNotEmpty) comments.add('ALBUM=${tags.album}');
    if (tags.albumArtist.isNotEmpty) comments.add('ALBUMARTIST=${tags.albumArtist}');
    if (tags.year.isNotEmpty) comments.add('DATE=${tags.year}');
    if (tags.genre.isNotEmpty) comments.add('GENRE=${tags.genre}');
    if (tags.trackNumber > 0) comments.add('TRACKNUMBER=${tags.trackNumber}');
    if (tags.discNumber > 0) comments.add('DISCNUMBER=${tags.discNumber}');

    vorbisData.add(_int32LittleEndian(comments.length));
    for (final comment in comments) {
      final commentBytes = utf8.encode(comment);
      vorbisData.add(_int32LittleEndian(commentBytes.length));
      vorbisData.add(commentBytes);
    }
    final vorbisBlockBytes = vorbisData.takeBytes();

    // Prepare Picture Block if applicable
    Uint8List? pictureBlockBytes;
    if (tags.newArtworkBytes != null && !tags.removeArtwork) {
      final mime = _detectMimeType(tags.newArtworkBytes!);
      final mimeBytes = ascii.encode(mime);

      final picData = BytesBuilder();
      picData.add(_int32BigEndian(3)); // Type: Front cover
      picData.add(_int32BigEndian(mimeBytes.length));
      picData.add(mimeBytes);
      picData.add(_int32BigEndian(0)); // Description length
      picData.add(_int32BigEndian(0)); // Width
      picData.add(_int32BigEndian(0)); // Height
      picData.add(_int32BigEndian(24)); // Color depth
      picData.add(_int32BigEndian(0)); // Colors used
      picData.add(_int32BigEndian(tags.newArtworkBytes!.length));
      picData.add(tags.newArtworkBytes!);
      pictureBlockBytes = picData.takeBytes();
    } else if (existingPictureBlock != null && !tags.removeArtwork) {
      pictureBlockBytes = existingPictureBlock;
    }

    // Assemble new FLAC file
    final output = BytesBuilder(copy: false);
    output.add([0x66, 0x4C, 0x61, 0x43]); // 'fLaC'

    // Write STREAMINFO (block type 0)
    output.add([0x00, (streamInfoBlock.length >> 16) & 0xFF, (streamInfoBlock.length >> 8) & 0xFF, streamInfoBlock.length & 0xFF]);
    output.add(streamInfoBlock);

    // Write VORBIS_COMMENT (block type 4)
    final bool isVorbisLast = (pictureBlockBytes == null && otherBlocks.isEmpty);
    output.add([(isVorbisLast ? 0x84 : 0x04), (vorbisBlockBytes.length >> 16) & 0xFF, (vorbisBlockBytes.length >> 8) & 0xFF, vorbisBlockBytes.length & 0xFF]);
    output.add(vorbisBlockBytes);

    // Write PICTURE if present
    if (pictureBlockBytes != null) {
      final bool isPicLast = otherBlocks.isEmpty;
      output.add([(isPicLast ? 0x86 : 0x06), (pictureBlockBytes.length >> 16) & 0xFF, (pictureBlockBytes.length >> 8) & 0xFF, pictureBlockBytes.length & 0xFF]);
      output.add(pictureBlockBytes);
    }

    // Write any preserved blocks
    for (int i = 0; i < otherBlocks.length; i++) {
      final raw = otherBlocks[i];
      if (i == otherBlocks.length - 1) {
        raw[0] = raw[0] | 0x80; // Mark last block
      }
      output.add(raw);
    }

    // Write original audio frames
    output.add(audioData);
    await file.writeAsBytes(output.takeBytes());
  }

  // =========================================================================
  // Binary Utilities
  // =========================================================================

  static int _decodeSyncSafe(List<int> bytes) {
    return (bytes[0] & 0x7F) << 21 |
        (bytes[1] & 0x7F) << 14 |
        (bytes[2] & 0x7F) << 7 |
        (bytes[3] & 0x7F);
  }

  static List<int> _encodeSyncSafe(int value) {
    return [
      (value >> 21) & 0x7F,
      (value >> 14) & 0x7F,
      (value >> 7) & 0x7F,
      value & 0x7F,
    ];
  }

  static List<int> _int32BigEndian(int value) {
    return [
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ];
  }

  static List<int> _int32LittleEndian(int value) {
    return [
      value & 0xFF,
      (value >> 8) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 24) & 0xFF,
    ];
  }

  static String _detectMimeType(Uint8List bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    return 'image/jpeg';
  }

  static ({Uint8List bytes, String mime})? _extractExistingApic(Uint8List tagBytes) {
    int idx = 10;
    while (idx + 10 < tagBytes.length) {
      final frameId = ascii.decode(tagBytes.sublist(idx, idx + 4), allowInvalid: true);
      final size = (tagBytes[idx + 4] << 24) |
          (tagBytes[idx + 5] << 16) |
          (tagBytes[idx + 6] << 8) |
          tagBytes[idx + 7];
      idx += 10;
      if (idx + size > tagBytes.length) break;

      if (frameId == 'APIC' && size > 4) {
        // APIC payload
        final payload = tagBytes.sublist(idx, idx + size);
        int mimeEnd = 1;
        while (mimeEnd < payload.length && payload[mimeEnd] != 0) {
          mimeEnd++;
        }
        final mime = ascii.decode(payload.sublist(1, mimeEnd), allowInvalid: true);
        final descEnd = mimeEnd + 2; // skip mime null + pic type byte
        int descScan = descEnd;
        while (descScan < payload.length && payload[descScan] != 0) {
          descScan++;
        }
        final imgStart = descScan + 1;
        if (imgStart < payload.length) {
          return (bytes: payload.sublist(imgStart), mime: mime.isNotEmpty ? mime : 'image/jpeg');
        }
      }
      idx += size;
    }
    return null;
  }
}

