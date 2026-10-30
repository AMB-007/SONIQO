import os
import json
import logging
from typing import List, Dict, Any, Tuple, Optional
from sqlalchemy import select, func, or_, and_, desc
from sqlalchemy.orm import Session, joinedload
from fastapi import HTTPException, status

from app.models.models import (
    Song,
    Artist,
    Album,
    Genre,
    Mood,
    SongGenre,
    SongMood,
    SongMetadata,
    Favorite,
    PlayHistory,
    ImportedLocation,
)
from app.schemas.library import (
    LibraryCollectionsResponse,
    LibraryCollectionItem,
    SmartPlaylistRules,
    SmartRule,
    ImportedLocationCreate,
    ImportedLocationResponse,
    BulkSongCreateRequest,
    BulkSongCreateResponse,
    BulkSongUpdateRequest,
    BulkSongUpdateResponse,
)
from app.schemas.song import SongResponse, SongCreate
from app.services.song_service import SongService, normalize_path, normalize_name

logger = logging.getLogger("music_player_api.library_service")

# Standard core languages required by specification
CORE_LANGUAGES = ["English", "Malayalam", "Hindi", "Tamil", "Unknown / Other"]

# Standard core moods required by specification
CORE_MOODS = [
    "Happy",
    "Sad",
    "Romantic",
    "Calm",
    "Energetic",
    "Emotional",
    "Focus",
    "Devotional",
    "Unclassified",
]


class LibraryService:
    @classmethod
    def get_collections_summary(cls, db: Session) -> LibraryCollectionsResponse:
        """Computes live aggregated counts for all virtual collections from MySQL."""
        total_songs = db.execute(select(func.count(Song.id))).scalar() or 0

        # 1. Languages
        lang_counts: Dict[str, int] = {lang: 0 for lang in CORE_LANGUAGES}
        lang_rows = db.execute(
            select(SongMetadata.language, func.count(SongMetadata.song_id))
            .group_by(SongMetadata.language)
        ).fetchall()

        for lang_val, count in lang_rows:
            if not lang_val or lang_val.strip().lower() in ("unknown", "unknown / other", "other", ""):
                lang_counts["Unknown / Other"] += count
            else:
                matched = False
                for core_l in ["English", "Malayalam", "Hindi", "Tamil"]:
                    if core_l.lower() == lang_val.strip().lower():
                        lang_counts[core_l] += count
                        matched = True
                        break
                if not matched:
                    clean = lang_val.strip()
                    lang_counts[clean] = lang_counts.get(clean, 0) + count

        # Check songs with no SongMetadata record at all -> classify as Unknown / Other
        songs_without_meta = (
            db.execute(
                select(func.count(Song.id))
                .outerjoin(Song.metadata_info)
                .where(SongMetadata.song_id.is_(None))
            ).scalar()
            or 0
        )
        lang_counts["Unknown / Other"] += songs_without_meta

        language_items = [
            LibraryCollectionItem(name=k, count=v)
            for k, v in lang_counts.items()
            if v > 0 or k in CORE_LANGUAGES
        ]

        # 2. Moods
        mood_counts: Dict[str, int] = {m: 0 for m in CORE_MOODS}
        mood_rows = db.execute(
            select(Mood.name, func.count(SongMood.song_id))
            .join(SongMood, Mood.id == SongMood.mood_id)
            .group_by(Mood.name)
        ).fetchall()

        for mood_name, count in mood_rows:
            matched = False
            for core_m in CORE_MOODS:
                if core_m.lower() == mood_name.strip().lower():
                    mood_counts[core_m] += count
                    matched = True
                    break
            if not matched:
                clean = mood_name.strip()
                mood_counts[clean] = mood_counts.get(clean, 0) + count

        # Songs without any mood associated -> Unclassified
        songs_without_mood = (
            db.execute(
                select(func.count(Song.id))
                .outerjoin(Song.moods)
                .where(Mood.id.is_(None))
            ).scalar()
            or 0
        )
        mood_counts["Unclassified"] += songs_without_mood

        mood_items = [
            LibraryCollectionItem(name=k, count=v)
            for k, v in mood_counts.items()
            if v > 0 or k in CORE_MOODS
        ]

        # 3. Genres
        genre_rows = db.execute(
            select(Genre.name, func.count(SongGenre.song_id))
            .join(SongGenre, Genre.id == SongGenre.genre_id)
            .group_by(Genre.name)
            .order_by(desc(func.count(SongGenre.song_id)))
        ).fetchall()
        genre_items = [
            LibraryCollectionItem(name=r[0], count=r[1]) for r in genre_rows
        ]

        # 4. Artists
        artist_rows = db.execute(
            select(Artist.name, func.count(Song.id))
            .join(Song, Artist.id == Song.artist_id)
            .group_by(Artist.name)
            .order_by(desc(func.count(Song.id)))
        ).fetchall()
        artist_items = [
            LibraryCollectionItem(name=r[0], count=r[1]) for r in artist_rows
        ]

        # 5. Albums
        album_rows = db.execute(
            select(Album.title, func.count(Song.id))
            .join(Song, Album.id == Song.album_id)
            .group_by(Album.title)
            .order_by(desc(func.count(Song.id)))
        ).fetchall()
        album_items = [
            LibraryCollectionItem(name=r[0], count=r[1]) for r in album_rows
        ]

        # 6. System Smart Collections counts
        fav_count = db.execute(select(func.count(Favorite.id))).scalar() or 0
        history_count = db.execute(select(func.count(func.distinct(PlayHistory.song_id)))).scalar() or 0
        missing_count = db.execute(select(func.count(Song.id)).where(Song.is_available.is_(False))).scalar() or 0
        most_played_count = (
            db.execute(
                select(func.count(Song.id)).where(Song.play_count > 0)
            ).scalar()
            or 0
        )

        system_playlists = [
            LibraryCollectionItem(name="All Songs", count=total_songs),
            LibraryCollectionItem(name="Favorites", count=fav_count),
            LibraryCollectionItem(name="Recently Added", count=min(total_songs, 50)),
            LibraryCollectionItem(name="Recently Played", count=history_count),
            LibraryCollectionItem(name="Most Played", count=most_played_count),
            LibraryCollectionItem(name="Unavailable / Missing Files", count=missing_count),
        ]

        return LibraryCollectionsResponse(
            languages=language_items,
            moods=mood_items,
            genres=genre_items,
            artists=artist_items,
            albums=album_items,
            system_playlists=system_playlists,
            total_songs=total_songs,
        )

    @classmethod
    def evaluate_smart_rules(
        cls,
        db: Session,
        rules: SmartPlaylistRules,
        page: int = 1,
        limit: int = 50,
    ) -> Tuple[List[SongResponse], int]:
        """Safely evaluates smart playlist criteria without raw string SQL concatenation."""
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

        clauses = []
        for r in rules.rules:
            field = r.field.lower().strip()
            op = r.operator.lower().strip()
            val = r.value

            if field == "language":
                val_str = str(val).strip()
                if val_str.lower() in ("unknown", "unknown / other", "other"):
                    c = Song.id.in_(
                        select(Song.id)
                        .outerjoin(Song.metadata_info)
                        .where(
                            or_(
                                SongMetadata.language.is_(None),
                                SongMetadata.language == "",
                                SongMetadata.language.ilike("unknown%"),
                            )
                        )
                    )
                else:
                    c = Song.id.in_(
                        select(Song.id)
                        .join(Song.metadata_info)
                        .where(
                            or_(
                                SongMetadata.language.ilike(val_str),
                                SongMetadata.secondary_languages.ilike(f"%{val_str}%"),
                            )
                        )
                    )
                clauses.append(c)

            elif field == "mood":
                val_str = str(val).strip()
                if val_str.lower() in ("unclassified", "not classified", "none"):
                    c = Song.id.in_(
                        select(Song.id).outerjoin(Song.moods).where(Mood.id.is_(None))
                    )
                else:
                    c = Song.id.in_(
                        select(SongMood.song_id)
                        .join(Mood, SongMood.mood_id == Mood.id)
                        .where(Mood.name.ilike(val_str))
                    )
                clauses.append(c)

            elif field == "genre":
                val_str = str(val).strip()
                c = Song.id.in_(
                    select(SongGenre.song_id)
                    .join(Genre, SongGenre.genre_id == Genre.id)
                    .where(Genre.name.ilike(val_str))
                )
                clauses.append(c)

            elif field == "artist":
                val_str = str(val).strip()
                if op == "equals":
                    clauses.append(Artist.name.ilike(val_str))
                else:
                    clauses.append(Artist.name.ilike(f"%{val_str}%"))

            elif field == "album":
                val_str = str(val).strip()
                if op == "equals":
                    clauses.append(Album.title.ilike(val_str))
                else:
                    clauses.append(Album.title.ilike(f"%{val_str}%"))

            elif field == "is_favorite":
                is_fav = bool(val)
                if is_fav:
                    clauses.append(Song.id.in_(select(Favorite.song_id)))
                else:
                    clauses.append(Song.id.not_in(select(Favorite.song_id)))

            elif field == "is_available":
                clauses.append(Song.is_available.is_(bool(val)))

            elif field == "play_count":
                try:
                    num_val = int(val)
                    if op == "greater_than":
                        clauses.append(Song.play_count > num_val)
                    elif op == "less_than":
                        clauses.append(Song.play_count < num_val)
                    else:
                        clauses.append(Song.play_count >= num_val)
                except (ValueError, TypeError):
                    pass

        if clauses:
            if rules.operator.upper() == "OR":
                stmt = stmt.where(or_(*clauses))
            else:
                stmt = stmt.where(and_(*clauses))

        count_stmt = select(func.count()).select_from(stmt.order_by(None).subquery())
        total = db.execute(count_stmt).scalar() or 0

        offset = (page - 1) * limit
        stmt = stmt.order_by(Song.id.desc()).offset(offset).limit(limit)
        songs = db.execute(stmt).unique().scalars().all()

        return [SongService.to_response(s) for s in songs], total

    @classmethod
    def register_location(cls, db: Session, data: ImportedLocationCreate) -> ImportedLocationResponse:
        """Registers or updates a scanned folder location in MySQL."""
        path_clean = data.folder_path.strip().replace("\\", "/")
        loc = db.execute(select(ImportedLocation).where(ImportedLocation.folder_path == path_clean)).scalar_one_or_none()
        if not loc:
            loc = ImportedLocation(
                folder_path=path_clean,
                is_recursive=data.is_recursive,
                song_count=data.song_count or 0,
            )
            db.add(loc)
        else:
            loc.is_recursive = data.is_recursive
            if data.song_count:
                loc.song_count = data.song_count
            loc.last_scanned_at = func.now()

        db.commit()
        db.refresh(loc)
        return ImportedLocationResponse.model_validate(loc)

    @classmethod
    def get_locations(cls, db: Session) -> List[ImportedLocationResponse]:
        """Lists all registered imported directories."""
        locs = db.execute(select(ImportedLocation).order_by(ImportedLocation.created_at.desc())).scalars().all()
        return [ImportedLocationResponse.model_validate(l) for l in locs]

    @classmethod
    def bulk_create_songs(cls, db: Session, data: BulkSongCreateRequest) -> BulkSongCreateResponse:
        """Efficiently registers a batch of imported songs with deduplication,
        shared artist/album caching, and a single database transaction.
        Eliminates N+1 query patterns during large library folder imports.
        """
        if not data.songs:
            return BulkSongCreateResponse(created_count=0, skipped_count=0, songs=[])

        # 1. Normalize paths and identify existing songs in MySQL
        norm_to_item: Dict[str, SongCreate] = {}
        for s in data.songs:
            np = normalize_path(s.file_path)
            if np not in norm_to_item:
                norm_to_item[np] = s

        existing_rows = db.execute(
            select(Song.normalized_path, Song.id).where(Song.normalized_path.in_(list(norm_to_item.keys())))
        ).fetchall()
        existing_norm_paths = {row[0] for row in existing_rows}

        to_create: List[SongCreate] = []
        skipped_count = 0
        seen_in_batch = set()

        for s in data.songs:
            np = normalize_path(s.file_path)
            if np in existing_norm_paths or np in seen_in_batch:
                skipped_count += 1
                continue
            seen_in_batch.add(np)
            to_create.append(s)

        if not to_create:
            return BulkSongCreateResponse(created_count=0, skipped_count=skipped_count, songs=[])

        # 2. Batch resolve Artists
        raw_artist_names = {s.artist_name.strip() for s in to_create if s.artist_name and s.artist_name.strip()}
        norm_to_artist_display = {normalize_name(name): name for name in raw_artist_names}
        artist_cache: Dict[str, Artist] = {}

        if norm_to_artist_display:
            existing_artists = db.execute(
                select(Artist).where(Artist.normalized_name.in_(list(norm_to_artist_display.keys())))
            ).scalars().all()
            for a in existing_artists:
                artist_cache[a.normalized_name] = a

            for norm_name, display_name in norm_to_artist_display.items():
                if norm_name not in artist_cache:
                    new_artist = Artist(name=display_name, normalized_name=norm_name)
                    db.add(new_artist)
                    artist_cache[norm_name] = new_artist

            db.flush()

        # 3. Batch resolve Albums
        raw_albums = {
            (
                s.album_title.strip(),
                artist_cache[normalize_name(s.artist_name.strip())].id
                if (s.artist_name and s.artist_name.strip() and normalize_name(s.artist_name.strip()) in artist_cache)
                else None,
                s.release_year,
            )
            for s in to_create
            if s.album_title and s.album_title.strip()
        }
        album_titles = {alb[0] for alb in raw_albums}
        album_cache: Dict[Tuple[str, Optional[int]], Album] = {}

        if album_titles:
            existing_albums = db.execute(
                select(Album).where(Album.title.in_(list(album_titles)))
            ).scalars().all()
            for alb in existing_albums:
                album_cache[(alb.title, alb.artist_id)] = alb

            for title, artist_id, release_year in raw_albums:
                if (title, artist_id) not in album_cache:
                    new_album = Album(title=title, artist_id=artist_id, release_year=release_year)
                    db.add(new_album)
                    album_cache[(title, artist_id)] = new_album

            db.flush()

        # 4. Batch resolve Genres
        raw_genre_names = {g.strip() for s in to_create if s.genres for g in s.genres if g and g.strip()}
        genre_cache: Dict[str, Genre] = {}

        if raw_genre_names:
            norm_genre_map = {g.lower(): g for g in raw_genre_names}
            existing_genres = db.execute(
                select(Genre).where(func.lower(Genre.name).in_(list(norm_genre_map.keys())))
            ).scalars().all()
            for g in existing_genres:
                genre_cache[g.name.lower()] = g

            for norm_g, orig_g in norm_genre_map.items():
                if norm_g not in genre_cache:
                    new_g = Genre(name=orig_g)
                    db.add(new_g)
                    genre_cache[norm_g] = new_g

            db.flush()

        # 5. Batch resolve Moods
        raw_mood_names = {m.strip() for s in to_create if s.moods for m in s.moods if m and m.strip()}
        mood_cache: Dict[str, Mood] = {}

        if raw_mood_names:
            norm_mood_map = {m.lower(): m for m in raw_mood_names}
            existing_moods = db.execute(
                select(Mood).where(func.lower(Mood.name).in_(list(norm_mood_map.keys())))
            ).scalars().all()
            for m in existing_moods:
                mood_cache[m.name.lower()] = m

            for norm_m, orig_m in norm_mood_map.items():
                if norm_m not in mood_cache:
                    new_m = Mood(name=orig_m)
                    db.add(new_m)
                    mood_cache[norm_m] = new_m

            db.flush()

        # 6. Bulk create Songs
        created_songs: List[Song] = []
        for s in to_create:
            np = normalize_path(s.file_path)
            file_name = s.file_name or os.path.basename(s.file_path.replace("\\", "/"))

            artist = None
            if s.artist_name and s.artist_name.strip():
                artist = artist_cache.get(normalize_name(s.artist_name.strip()))

            album = None
            if s.album_title and s.album_title.strip():
                album = album_cache.get((s.album_title.strip(), artist.id if artist else None))

            song = Song(
                title=s.title.strip(),
                artist_id=artist.id if artist else None,
                album_id=album.id if album else None,
                file_path=s.file_path.strip(),
                normalized_path=np,
                content_hash=s.content_hash,
                artwork_path=s.artwork_path,
                file_name=file_name,
                file_format=s.file_format.strip().upper() if s.file_format else "AUDIO",
                file_size_bytes=s.file_size_bytes,
                duration_ms=s.duration_ms or 0,
                play_count=s.play_count or 0,
                track_number=s.track_number,
                is_available=True,
                source_type=s.source_type or "LOCAL_FILE",
            )

            if s.genres:
                for g_name in s.genres:
                    if g_name and g_name.strip():
                        g = genre_cache.get(g_name.strip().lower())
                        if g:
                            song.genres.append(g)

            if s.moods:
                for m_name in s.moods:
                    if m_name and m_name.strip():
                        m = mood_cache.get(m_name.strip().lower())
                        if m:
                            song.moods.append(m)

            db.add(song)
            created_songs.append(song)

        db.flush()

        # 7. Bulk create SongMetadata
        for s, song in zip(to_create, created_songs):
            if s.language or s.secondary_languages or s.language_verified:
                meta = SongMetadata(
                    song_id=song.id,
                    language=s.language.strip() if s.language else None,
                    language_verified=s.language_verified or False,
                    secondary_languages=s.secondary_languages.strip() if s.secondary_languages else None,
                )
                db.add(meta)

        db.commit()

        # 8. Eager load full created song graph to construct responses efficiently
        created_ids = [s.id for s in created_songs]
        loaded_songs = db.execute(
            select(Song)
            .options(
                joinedload(Song.artist),
                joinedload(Song.album),
                joinedload(Song.genres),
                joinedload(Song.moods),
                joinedload(Song.metadata_info),
                joinedload(Song.favorite),
            )
            .where(Song.id.in_(created_ids))
        ).unique().scalars().all()

        responses = [SongService.to_response(s) for s in loaded_songs]
        logger.info(f"Bulk imported {len(responses)} songs, skipped {skipped_count} duplicates.")

        return BulkSongCreateResponse(
            created_count=len(responses),
            skipped_count=skipped_count,
            songs=responses,
        )

    @classmethod
    def bulk_update_songs(cls, db: Session, data: BulkSongUpdateRequest) -> BulkSongUpdateResponse:
        """Batch updates language classification and tags for multiple songs in a single transaction."""
        if not data.song_ids:
            return BulkSongUpdateResponse(updated_count=0, affected_ids=[])

        songs = db.execute(
            select(Song)
            .options(
                joinedload(Song.metadata_info),
                joinedload(Song.moods),
                joinedload(Song.genres),
            )
            .where(Song.id.in_(data.song_ids))
        ).unique().scalars().all()

        if not songs:
            return BulkSongUpdateResponse(updated_count=0, affected_ids=[])

        mood_objs = []
        if data.moods is not None:
            mood_objs = [SongService.get_or_create_mood(db, m) for m in data.moods if m.strip()]

        genre_objs = []
        if data.genres is not None:
            genre_objs = [SongService.get_or_create_genre(db, g) for g in data.genres if g.strip()]

        affected_ids = []
        for song in songs:
            affected_ids.append(song.id)
            if data.moods is not None:
                song.moods = list(mood_objs)
            if data.genres is not None:
                song.genres = list(genre_objs)

            if data.language is not None or data.language_verified is not None or data.secondary_languages is not None:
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
                meta.metadata_source = "USER_MANUAL"

        db.commit()
        logger.info(f"Bulk updated {len(affected_ids)} songs metadata.")
        return BulkSongUpdateResponse(updated_count=len(affected_ids), affected_ids=affected_ids)

