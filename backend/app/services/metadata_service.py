from typing import List, Optional
from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload
from fastapi import HTTPException, status

from app.models.models import Genre, Mood, Song, SongMetadata
from app.schemas.metadata import GenreResponse, MoodResponse, SongMetadataResponse, SongMetadataUpdate
from app.services.song_service import SongService


class MetadataService:
    @classmethod
    def get_genres(cls, db: Session) -> List[GenreResponse]:
        genres = db.execute(select(Genre).order_by(Genre.name.asc())).scalars().all()
        return [GenreResponse(id=g.id, name=g.name) for g in genres]

    @classmethod
    def get_moods(cls, db: Session) -> List[MoodResponse]:
        moods = db.execute(select(Mood).order_by(Mood.name.asc())).scalars().all()
        return [MoodResponse(id=m.id, name=m.name) for m in moods]

    @classmethod
    def get_song_metadata(cls, db: Session, song_id: int) -> SongMetadataResponse:
        song = (
            db.execute(
                select(Song)
                .options(
                    joinedload(Song.metadata_info),
                    joinedload(Song.genres),
                    joinedload(Song.moods),
                )
                .where(Song.id == song_id)
            )
            .unique()
            .scalar_one_or_none()
        )
        if not song:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song {song_id} not found.")

        meta = song.metadata_info
        return SongMetadataResponse(
            song_id=song.id,
            language=meta.language if meta else None,
            metadata_source=meta.metadata_source if meta else "ID3",
            confidence_score=float(meta.confidence_score) if meta and meta.confidence_score is not None else None,
            analyzed_at=meta.analyzed_at if meta else None,
            updated_at=meta.updated_at if meta else song.updated_at,
            genres=[g.name for g in song.genres],
            moods=[m.name for m in song.moods],
        )

    @classmethod
    def update_song_metadata(
        cls, db: Session, song_id: int, data: SongMetadataUpdate
    ) -> SongMetadataResponse:
        song = (
            db.execute(
                select(Song)
                .options(
                    joinedload(Song.metadata_info),
                    joinedload(Song.genres),
                    joinedload(Song.moods),
                )
                .where(Song.id == song_id)
            )
            .unique()
            .scalar_one_or_none()
        )
        if not song:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song {song_id} not found.")

        meta = song.metadata_info
        if not meta:
            meta = SongMetadata(song_id=song.id)
            db.add(meta)

        if data.language is not None:
            meta.language = data.language.strip()
        if data.metadata_source is not None:
            meta.metadata_source = data.metadata_source.strip()
        if data.confidence_score is not None:
            meta.confidence_score = data.confidence_score

        if data.genres is not None:
            song.genres = [SongService.get_or_create_genre(db, g) for g in data.genres if g.strip()]

        if data.moods is not None:
            song.moods = [SongService.get_or_create_mood(db, m) for m in data.moods if m.strip()]

        db.commit()
        db.refresh(meta)
        db.refresh(song)

        return SongMetadataResponse(
            song_id=song.id,
            language=meta.language,
            metadata_source=meta.metadata_source,
            confidence_score=float(meta.confidence_score) if meta.confidence_score is not None else None,
            analyzed_at=meta.analyzed_at,
            updated_at=meta.updated_at,
            genres=[g.name for g in song.genres],
            moods=[m.name for m in song.moods],
        )
