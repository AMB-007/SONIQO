from datetime import datetime
from typing import List, Tuple
from sqlalchemy import select, func
from sqlalchemy.orm import Session, joinedload
from fastapi import HTTPException, status

from app.models.models import PlayHistory, Song
from app.schemas.history import PlayHistoryCreate, PlayHistoryResponse
from app.services.song_service import SongService


class HistoryService:
    @classmethod
    def record_play(cls, db: Session, data: PlayHistoryCreate) -> PlayHistoryResponse:
        song = (
            db.execute(
                select(Song)
                .options(
                    joinedload(Song.artist),
                    joinedload(Song.album),
                    joinedload(Song.genres),
                    joinedload(Song.moods),
                    joinedload(Song.favorite),
                )
                .where(Song.id == data.song_id)
            )
            .unique()
            .scalar_one_or_none()
        )
        if not song:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song {data.song_id} not found.")

        # Update last_played_at on song
        song.last_played_at = datetime.now()

        # Add history entry
        entry = PlayHistory(
            song_id=data.song_id,
            playback_position_ms=data.playback_position_ms or 0,
        )
        db.add(entry)
        db.commit()
        db.refresh(entry)

        return PlayHistoryResponse(
            id=entry.id,
            song_id=entry.song_id,
            played_at=entry.played_at,
            playback_position_ms=entry.playback_position_ms,
            song=SongService.to_response(song),
        )

    @classmethod
    def get_history(cls, db: Session, page: int = 1, limit: int = 50) -> Tuple[List[PlayHistoryResponse], int]:
        total = db.execute(select(func.count(PlayHistory.id))).scalar() or 0
        offset = (page - 1) * limit
        stmt = (
            select(PlayHistory)
            .options(
                joinedload(PlayHistory.song).joinedload(Song.artist),
                joinedload(PlayHistory.song).joinedload(Song.album),
                joinedload(PlayHistory.song).joinedload(Song.genres),
                joinedload(PlayHistory.song).joinedload(Song.moods),
                joinedload(PlayHistory.song).joinedload(Song.favorite),
            )
            .order_by(PlayHistory.played_at.desc())
            .offset(offset)
            .limit(limit)
        )
        records = db.execute(stmt).unique().scalars().all()
        return [
            PlayHistoryResponse(
                id=r.id,
                song_id=r.song_id,
                played_at=r.played_at,
                playback_position_ms=r.playback_position_ms,
                song=SongService.to_response(r.song),
            )
            for r in records
        ], total
