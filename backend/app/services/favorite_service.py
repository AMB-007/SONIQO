from typing import List, Tuple
from sqlalchemy import select, func
from sqlalchemy.orm import Session, joinedload
from fastapi import HTTPException, status

from app.models.models import Favorite, Song
from app.schemas.favorite import FavoriteResponse
from app.services.song_service import SongService


class FavoriteService:
    @classmethod
    def get_favorites(cls, db: Session, page: int = 1, limit: int = 50) -> Tuple[List[FavoriteResponse], int]:
        total = db.execute(select(func.count(Favorite.id))).scalar() or 0
        offset = (page - 1) * limit
        stmt = (
            select(Favorite)
            .options(
                joinedload(Favorite.song).joinedload(Song.artist),
                joinedload(Favorite.song).joinedload(Song.album),
                joinedload(Favorite.song).joinedload(Song.genres),
                joinedload(Favorite.song).joinedload(Song.moods),
                joinedload(Favorite.song).joinedload(Song.favorite),
            )
            .order_by(Favorite.created_at.desc())
            .offset(offset)
            .limit(limit)
        )
        favs = db.execute(stmt).unique().scalars().all()
        return [
            FavoriteResponse(
                id=f.id,
                song_id=f.song_id,
                created_at=f.created_at,
                song=SongService.to_response(f.song),
            )
            for f in favs
        ], total

    @classmethod
    def add_favorite(cls, db: Session, song_id: int) -> FavoriteResponse:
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
                .where(Song.id == song_id)
            )
            .unique()
            .scalar_one_or_none()
        )
        if not song:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song {song_id} not found.")

        # Idempotent check
        existing = db.execute(select(Favorite).where(Favorite.song_id == song_id)).scalar_one_or_none()
        if existing:
            return FavoriteResponse(
                id=existing.id,
                song_id=existing.song_id,
                created_at=existing.created_at,
                song=SongService.to_response(song),
            )

        fav = Favorite(song_id=song_id)
        db.add(fav)
        db.commit()
        db.refresh(fav)

        return FavoriteResponse(
            id=fav.id,
            song_id=fav.song_id,
            created_at=fav.created_at,
            song=SongService.to_response(song),
        )

    @classmethod
    def remove_favorite(cls, db: Session, song_id: int) -> None:
        fav = db.execute(select(Favorite).where(Favorite.song_id == song_id)).scalar_one_or_none()
        if fav:
            db.delete(fav)
            db.commit()
