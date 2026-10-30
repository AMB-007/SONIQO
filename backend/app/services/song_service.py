import os
from typing import List, Optional, Tuple
from sqlalchemy import select, or_, func, and_
from sqlalchemy.orm import Session, joinedload
from fastapi import HTTPException, status

from app.models.models import Song, Artist, Album, Genre, Mood, SongMetadata, PlaylistSong, Favorite
from app.schemas.song import SongCreate, SongUpdate, SongResponse


def normalize_path(path: str) -> str:
    """Standardizes path casing and slashes for stable duplicate comparison."""
    clean = path.strip().replace("\\", "/")
    # Remove redundant slashes
    while "//" in clean:
        clean = clean.replace("//", "/")
    return clean.lower()


def normalize_name(name: str) -> str:
    """Standardizes entity names for duplicate detection."""
    return name.strip().lower()


class SongService:
    @staticmethod
    def to_response(song: Song) -> SongResponse:
        """Converts Song ORM model to validated SongResponse schema."""
        return SongResponse(
            id=song.id,
            title=song.title,
            artist_id=song.artist_id,
            artist_name=song.artist.name if song.artist else None,
            album_id=song.album_id,
            album_title=song.album.title if song.album else None,
            file_path=song.file_path,
            file_name=song.file_name,
            file_format=song.file_format,
            file_size_bytes=song.file_size_bytes,
            duration_ms=song.duration_ms,
            play_count=song.play_count if hasattr(song, "play_count") and song.play_count is not None else 0,
            track_number=song.track_number,
            date_added=song.date_added,
            last_played_at=song.last_played_at,
            is_available=song.is_available,
            source_type=song.source_type if hasattr(song, "source_type") and song.source_type else "LOCAL_FILE",
            content_hash=song.content_hash if hasattr(song, "content_hash") else None,
            artwork_path=song.artwork_path if hasattr(song, "artwork_path") else None,
            genres=[g.name for g in song.genres] if song.genres else [],
            moods=[m.name for m in song.moods] if song.moods else [],
            language=song.metadata_info.language if song.metadata_info else None,
            language_verified=song.metadata_info.language_verified if song.metadata_info and hasattr(song.metadata_info, "language_verified") else False,
            secondary_languages=song.metadata_info.secondary_languages if song.metadata_info and hasattr(song.metadata_info, "secondary_languages") else None,
            is_favorite=song.favorite is not None,
        )

    @classmethod
    def get_or_create_artist(cls, db: Session, name: str) -> Artist:
        name_clean = name.strip()
        norm = normalize_name(name_clean)
        artist = db.execute(select(Artist).where(Artist.normalized_name == norm)).scalar_one_or_none()
        if not artist:
            artist = Artist(name=name_clean, normalized_name=norm)
            db.add(artist)
            db.flush()
        return artist

    @classmethod
    def get_or_create_album(
        cls, db: Session, title: str, artist_id: Optional[int], release_year: Optional[int]
    ) -> Album:
        title_clean = title.strip()
        stmt = select(Album).where(Album.title == title_clean)
        if artist_id is not None:
            stmt = stmt.where(Album.artist_id == artist_id)
        else:
            stmt = stmt.where(Album.artist_id.is_(None))

        album = db.execute(stmt).scalar_one_or_none()
        if not album:
            album = Album(title=title_clean, artist_id=artist_id, release_year=release_year)
            db.add(album)
            db.flush()
        return album

    @classmethod
    def get_or_create_genre(cls, db: Session, name: str) -> Genre:
        name_clean = name.strip()
        genre = db.execute(select(Genre).where(func.lower(Genre.name) == name_clean.lower())).scalar_one_or_none()
        if not genre:
            genre = Genre(name=name_clean)
            db.add(genre)
            db.flush()
        return genre

    @classmethod
    def get_or_create_mood(cls, db: Session, name: str) -> Mood:
        name_clean = name.strip()
        mood = db.execute(select(Mood).where(func.lower(Mood.name) == name_clean.lower())).scalar_one_or_none()
        if not mood:
            mood = Mood(name=name_clean)
            db.add(mood)
            db.flush()
        return mood

    @classmethod
    def create_song(cls, db: Session, data: SongCreate) -> SongResponse:
        norm_path = normalize_path(data.file_path)

        # 1. Duplicate detection via normalized_path
        existing = db.execute(select(Song).where(Song.normalized_path == norm_path)).scalar_one_or_none()
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"Audio file '{data.file_path}' has already been imported (Song ID: {existing.id}).",
            )

        # 2. Extract or infer file name
        file_name = data.file_name
        if not file_name:
            file_name = os.path.basename(data.file_path.replace("\\", "/"))

        # 3. Handle Artist and Album
        artist = None
        if data.artist_name and data.artist_name.strip():
            artist = cls.get_or_create_artist(db, data.artist_name)

        album = None
        if data.album_title and data.album_title.strip():
            album = cls.get_or_create_album(db, data.album_title, artist.id if artist else None, data.release_year)

        # 4. Construct Song
        song = Song(
            title=data.title.strip(),
            artist_id=artist.id if artist else None,
            album_id=album.id if album else None,
            file_path=data.file_path.strip(),
            normalized_path=norm_path,
            content_hash=data.content_hash,
            artwork_path=data.artwork_path,
            file_name=file_name,
            file_format=data.file_format.strip().upper() if data.file_format else "AUDIO",
            file_size_bytes=data.file_size_bytes,
            duration_ms=data.duration_ms or 0,
            play_count=data.play_count or 0,
            track_number=data.track_number,
            is_available=True,
            source_type=data.source_type or "LOCAL_FILE",
        )
        db.add(song)
        db.flush()

        # 5. Handle Genres
        if data.genres:
            for g_name in data.genres:
                if g_name.strip():
                    g = cls.get_or_create_genre(db, g_name)
                    song.genres.append(g)

        # 6. Handle Moods
        if data.moods:
            for m_name in data.moods:
                if m_name.strip():
                    m = cls.get_or_create_mood(db, m_name)
                    song.moods.append(m)

        # 7. Handle Extended Metadata
        if data.language or data.secondary_languages or data.language_verified:
            meta = SongMetadata(
                song_id=song.id,
                language=data.language.strip() if data.language else None,
                language_verified=data.language_verified or False,
                secondary_languages=data.secondary_languages.strip() if data.secondary_languages else None,
                metadata_source="IMPORT",
            )
            db.add(meta)

        db.commit()
        db.refresh(song)
        return cls.to_response(song)

    @classmethod
    def get_song_by_id(cls, db: Session, song_id: int) -> Optional[SongResponse]:
        song = (
            db.execute(
                select(Song)
                .options(
                    joinedload(Song.artist),
                    joinedload(Song.album),
                    joinedload(Song.genres),
                    joinedload(Song.moods),
                    joinedload(Song.metadata_info),
                    joinedload(Song.favorite),
                )
                .where(Song.id == song_id)
            )
            .unique()
            .scalar_one_or_none()
        )
        return cls.to_response(song) if song else None

    @classmethod
    def get_songs(
        cls,
        db: Session,
        query: Optional[str] = None,
        artist_id: Optional[int] = None,
        album_id: Optional[int] = None,
        genre: Optional[str] = None,
        mood: Optional[str] = None,
        language: Optional[str] = None,
        sort_by: Optional[str] = None,
        is_available: Optional[bool] = None,
        page: int = 1,
        limit: int = 20,
    ) -> Tuple[List[SongResponse], int]:
        stmt = (
            select(Song)
            .options(
                joinedload(Song.artist),
                joinedload(Song.album),
                joinedload(Song.genres),
                joinedload(Song.moods),
                joinedload(Song.metadata_info),
                joinedload(Song.favorite),
            )
            .outerjoin(Song.artist)
            .outerjoin(Song.album)
        )

        conditions = []

        if is_available is not None:
            conditions.append(Song.is_available == is_available)

        if artist_id is not None:
            conditions.append(Song.artist_id == artist_id)

        if album_id is not None:
            conditions.append(Song.album_id == album_id)

        if query and query.strip():
            q_pat = f"%{query.strip()}%"
            conditions.append(
                or_(
                    Song.title.ilike(q_pat),
                    Artist.name.ilike(q_pat),
                    Album.title.ilike(q_pat),
                )
            )

        if genre and genre.strip():
            stmt = stmt.join(Song.genres).where(Genre.name.ilike(genre.strip()))

        if mood and mood.strip():
            stmt = stmt.join(Song.moods).where(Mood.name.ilike(mood.strip()))

        if language and language.strip():
            clean_lang = language.strip()
            if clean_lang.lower() in ("unknown", "unknown / other", "other"):
                stmt = stmt.outerjoin(Song.metadata_info).where(
                    or_(
                        SongMetadata.language.is_(None),
                        SongMetadata.language == "",
                        SongMetadata.language.ilike("unknown%"),
                    )
                )
            else:
                stmt = stmt.join(Song.metadata_info).where(
                    or_(
                        SongMetadata.language.ilike(clean_lang),
                        SongMetadata.secondary_languages.ilike(f"%{clean_lang}%"),
                    )
                )

        if conditions:
            stmt = stmt.where(and_(*conditions))

        # Order clause
        order_clause = Song.id.desc()
        if sort_by:
            sb = sort_by.lower().strip()
            if sb == "title":
                order_clause = Song.title.asc()
            elif sb == "artist":
                order_clause = func.coalesce(Artist.name, "").asc()
            elif sb == "album":
                order_clause = func.coalesce(Album.title, "").asc()
            elif sb == "date_added":
                order_clause = Song.date_added.desc()
            elif sb == "duration":
                order_clause = Song.duration_ms.desc()
            elif sb == "play_count":
                order_clause = Song.play_count.desc()

        # Total count query
        count_stmt = select(func.count()).select_from(stmt.order_by(None).subquery())
        total = db.execute(count_stmt).scalar() or 0

        # Paginated results
        offset = (page - 1) * limit
        stmt = stmt.order_by(order_clause).offset(offset).limit(limit)
        songs = db.execute(stmt).unique().scalars().all()

        return [cls.to_response(s) for s in songs], total

    @classmethod
    def update_song(cls, db: Session, song_id: int, data: SongUpdate) -> SongResponse:
        song = (
            db.execute(
                select(Song)
                .options(
                    joinedload(Song.artist),
                    joinedload(Song.album),
                    joinedload(Song.genres),
                    joinedload(Song.moods),
                    joinedload(Song.metadata_info),
                    joinedload(Song.favorite),
                )
                .where(Song.id == song_id)
            )
            .unique()
            .scalar_one_or_none()
        )

        if not song:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song with id {song_id} not found.")

        if data.title is not None:
            song.title = data.title.strip()

        if data.track_number is not None:
            song.track_number = data.track_number

        if data.is_available is not None:
            song.is_available = data.is_available

        if data.artist_name is not None:
            if data.artist_name.strip():
                artist = cls.get_or_create_artist(db, data.artist_name)
                song.artist_id = artist.id
            else:
                song.artist_id = None

        if data.album_title is not None:
            if data.album_title.strip():
                album = cls.get_or_create_album(db, data.album_title, song.artist_id, None)
                song.album_id = album.id
            else:
                song.album_id = None

        if data.content_hash is not None:
            song.content_hash = data.content_hash

        if data.artwork_path is not None:
            song.artwork_path = data.artwork_path

        if data.play_count is not None:
            song.play_count = data.play_count

        if data.genres is not None:
            song.genres = [cls.get_or_create_genre(db, g) for g in data.genres if g.strip()]

        if data.moods is not None:
            song.moods = [cls.get_or_create_mood(db, m) for m in data.moods if m.strip()]

        if (
            data.language is not None
            or data.language_verified is not None
            or data.secondary_languages is not None
        ):
            meta = song.metadata_info
            if not meta:
                meta = SongMetadata(song_id=song.id)
                db.add(meta)

            if data.language is not None:
                meta.language = data.language.strip() if data.language else None
            if data.language_verified is not None:
                meta.language_verified = data.language_verified
            if data.secondary_languages is not None:
                meta.secondary_languages = data.secondary_languages.strip() if data.secondary_languages else None

        db.commit()
        db.refresh(song)
        return cls.to_response(song)

    @classmethod
    def delete_song(cls, db: Session, song_id: int, force: bool = False) -> None:
        song = db.execute(select(Song).where(Song.id == song_id)).scalar_one_or_none()
        if not song:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song with id {song_id} not found.")

        if not force:
            # Check references in playlists or favorites
            in_playlists = db.execute(select(func.count()).select_from(PlaylistSong).where(PlaylistSong.song_id == song_id)).scalar() or 0
            is_fav = db.execute(select(func.count()).select_from(Favorite).where(Favorite.song_id == song_id)).scalar() or 0

            if in_playlists > 0 or is_fav > 0:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail=(
                        f"Song is referenced in {in_playlists} playlist(s) and {is_fav} favorite(s). "
                        "To protect your library, mark it as unavailable (is_available=false) via PATCH, "
                        "or specify force=true to delete permanently."
                    ),
                )

        db.delete(song)
        db.commit()
