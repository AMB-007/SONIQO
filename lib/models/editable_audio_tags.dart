import 'dart:typed_data';

/// Container for audio metadata fields that can be edited by the user.
class EditableAudioTags {
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String year;
  final String genre;
  final int trackNumber;
  final int discNumber;
  final Uint8List? newArtworkBytes;
  final bool removeArtwork;

  const EditableAudioTags({
    required this.title,
    required this.artist,
    required this.album,
    this.albumArtist = '',
    this.year = '',
    this.genre = '',
    this.trackNumber = 1,
    this.discNumber = 1,
    this.newArtworkBytes,
    this.removeArtwork = false,
  });

  EditableAudioTags copyWith({
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    String? year,
    String? genre,
    int? trackNumber,
    int? discNumber,
    Uint8List? newArtworkBytes,
    bool? removeArtwork,
  }) {
    return EditableAudioTags(
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArtist: albumArtist ?? this.albumArtist,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      trackNumber: trackNumber ?? this.trackNumber,
      discNumber: discNumber ?? this.discNumber,
      newArtworkBytes: newArtworkBytes ?? this.newArtworkBytes,
      removeArtwork: removeArtwork ?? this.removeArtwork,
    );
  }
}

