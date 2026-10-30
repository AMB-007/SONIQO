from datetime import datetime
from typing import List, Optional
from sqlalchemy import (
    Integer,
    SmallInteger,
    String,
    Text,
    Boolean,
    Numeric,
    DateTime,
    ForeignKey,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base, BigIntId


class Artist(Base):
    __tablename__ = "artists"

    id: Mapped[int] = mapped_column(BigIntId, primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    normalized_name: Mapped[str] = mapped_column(String(255), nullable=False, unique=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)

    # Relationships
    songs: Mapped[List["Song"]] = relationship("Song", back_populates="artist")
    albums: Mapped[List["Album"]] = relationship("Album", back_populates="artist")


class Album(Base):
    __tablename__ = "albums"

    id: Mapped[int] = mapped_column(BigIntId, primary_key=True, autoincrement=True)
    title: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    artist_id: Mapped[Optional[int]] = mapped_column(
        BigIntId, ForeignKey("artists.id", ondelete="SET NULL", onupdate="CASCADE"), nullable=True, index=True
    )
    release_year: Mapped[Optional[int]] = mapped_column(SmallInteger, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)

    # Relationships
    artist: Mapped[Optional["Artist"]] = relationship("Artist", back_populates="albums")
    songs: Mapped[List["Song"]] = relationship("Song", back_populates="album")


class SongGenre(Base):
    __tablename__ = "song_genres"

    song_id: Mapped[int] = mapped_column(
        BigIntId, ForeignKey("songs.id", ondelete="CASCADE", onupdate="CASCADE"), primary_key=True
    )
    genre_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("genres.id", ondelete="CASCADE", onupdate="CASCADE"), primary_key=True, index=True
    )


class SongMood(Base):
    __tablename__ = "song_moods"

    song_id: Mapped[int] = mapped_column(
        BigIntId, ForeignKey("songs.id", ondelete="CASCADE", onupdate="CASCADE"), primary_key=True
    )
    mood_id: Mapped[int] = mapped_column(
        Integer, ForeignKey("moods.id", ondelete="CASCADE", onupdate="CASCADE"), primary_key=True, index=True
    )


class Genre(Base):
    __tablename__ = "genres"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(String(100), nullable=False, unique=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)

    songs: Mapped[List["Song"]] = relationship("Song", secondary="song_genres", back_populates="genres")


class Mood(Base):
    __tablename__ = "moods"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(String(100), nullable=False, unique=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)

    songs: Mapped[List["Song"]] = relationship("Song", secondary="song_moods", back_populates="moods")


class Song(Base):
    __tablename__ = "songs"

    id: Mapped[int] = mapped_column(BigIntId, primary_key=True, autoincrement=True)
    title: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    artist_id: Mapped[Optional[int]] = mapped_column(
        BigIntId, ForeignKey("artists.id", ondelete="SET NULL", onupdate="CASCADE"), nullable=True, index=True
    )
    album_id: Mapped[Optional[int]] = mapped_column(
        BigIntId, ForeignKey("albums.id", ondelete="SET NULL", onupdate="CASCADE"), nullable=True, index=True
    )
    file_path: Mapped[str] = mapped_column(String(1024), nullable=False)
    normalized_path: Mapped[str] = mapped_column(String(768), nullable=False, unique=True)
    content_hash: Mapped[Optional[str]] = mapped_column(String(64), nullable=True, index=True)
    artwork_path: Mapped[Optional[str]] = mapped_column(String(768), nullable=True)
    file_name: Mapped[str] = mapped_column(String(255), nullable=False)
    file_format: Mapped[str] = mapped_column(String(16), nullable=False)
    file_size_bytes: Mapped[Optional[int]] = mapped_column(BigIntId, nullable=True)
    duration_ms: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    play_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False, index=True)
    track_number: Mapped[Optional[int]] = mapped_column(Integer, nullable=True)
    date_added: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False, index=True)
    last_played_at: Mapped[Optional[datetime]] = mapped_column(DateTime, nullable=True, index=True)
    is_available: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False, index=True)
    source_type: Mapped[str] = mapped_column(String(32), default="LOCAL_FILE", nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime, server_default=func.now(), onupdate=func.now(), nullable=False
    )

    # Relationships
    artist: Mapped[Optional["Artist"]] = relationship("Artist", back_populates="songs")
    album: Mapped[Optional["Album"]] = relationship("Album", back_populates="songs")
    genres: Mapped[List["Genre"]] = relationship("Genre", secondary="song_genres", back_populates="songs")
    moods: Mapped[List["Mood"]] = relationship("Mood", secondary="song_moods", back_populates="songs")
    metadata_info: Mapped[Optional["SongMetadata"]] = relationship(
        "SongMetadata", uselist=False, back_populates="song", cascade="all, delete-orphan"
    )
    playlist_associations: Mapped[List["PlaylistSong"]] = relationship(
        "PlaylistSong", back_populates="song", cascade="all, delete-orphan"
    )
    favorite: Mapped[Optional["Favorite"]] = relationship(
        "Favorite", uselist=False, back_populates="song", cascade="all, delete-orphan"
    )
    play_records: Mapped[List["PlayHistory"]] = relationship(
        "PlayHistory", back_populates="song", cascade="all, delete-orphan"
    )


class SongMetadata(Base):
    __tablename__ = "song_metadata"

    song_id: Mapped[int] = mapped_column(
        BigIntId, ForeignKey("songs.id", ondelete="CASCADE", onupdate="CASCADE"), primary_key=True
    )
    language: Mapped[Optional[str]] = mapped_column(String(64), nullable=True, index=True)
    language_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    secondary_languages: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    metadata_source: Mapped[str] = mapped_column(String(64), default="ID3", nullable=False)
    confidence_score: Mapped[Optional[float]] = mapped_column(Numeric(5, 4), nullable=True)
    analyzed_at: Mapped[Optional[datetime]] = mapped_column(DateTime, nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime, server_default=func.now(), onupdate=func.now(), nullable=False
    )

    song: Mapped["Song"] = relationship("Song", back_populates="metadata_info")


class Playlist(Base):
    __tablename__ = "playlists"

    id: Mapped[int] = mapped_column(BigIntId, primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    description: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    playlist_type: Mapped[str] = mapped_column(String(16), default="MANUAL", nullable=False)
    rules_json: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime, server_default=func.now(), onupdate=func.now(), nullable=False
    )


    playlist_songs: Mapped[List["PlaylistSong"]] = relationship(
        "PlaylistSong",
        back_populates="playlist",
        order_by="PlaylistSong.position",
        cascade="all, delete-orphan",
    )


class PlaylistSong(Base):
    __tablename__ = "playlist_songs"

    playlist_id: Mapped[int] = mapped_column(
        BigIntId, ForeignKey("playlists.id", ondelete="CASCADE", onupdate="CASCADE"), primary_key=True
    )
    song_id: Mapped[int] = mapped_column(
        BigIntId, ForeignKey("songs.id", ondelete="CASCADE", onupdate="CASCADE"), primary_key=True, index=True
    )
    position: Mapped[int] = mapped_column(Integer, nullable=False, index=True)
    added_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)

    playlist: Mapped["Playlist"] = relationship("Playlist", back_populates="playlist_songs")
    song: Mapped["Song"] = relationship("Song", back_populates="playlist_associations")


class Favorite(Base):
    __tablename__ = "favorites"

    id: Mapped[int] = mapped_column(BigIntId, primary_key=True, autoincrement=True)
    song_id: Mapped[int] = mapped_column(
        BigIntId, ForeignKey("songs.id", ondelete="CASCADE", onupdate="CASCADE"), unique=True, nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)

    song: Mapped["Song"] = relationship("Song", back_populates="favorite")


class PlayHistory(Base):
    __tablename__ = "play_history"

    id: Mapped[int] = mapped_column(BigIntId, primary_key=True, autoincrement=True)
    song_id: Mapped[int] = mapped_column(
        BigIntId, ForeignKey("songs.id", ondelete="CASCADE", onupdate="CASCADE"), nullable=False, index=True
    )
    played_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False, index=True)
    playback_position_ms: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    song: Mapped["Song"] = relationship("Song", back_populates="play_records")


class SchemaMigration(Base):
    __tablename__ = "schema_migrations"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    migration_name: Mapped[str] = mapped_column(String(255), unique=True, nullable=False)
    applied_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)


class ImportedLocation(Base):
    __tablename__ = "imported_locations"

    id: Mapped[int] = mapped_column(BigIntId, primary_key=True, autoincrement=True)
    folder_path: Mapped[str] = mapped_column(String(768), nullable=False, unique=True)
    is_recursive: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    song_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    last_scanned_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime, server_default=func.now(), onupdate=func.now(), nullable=False
    )
