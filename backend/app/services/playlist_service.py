from typing import List, Optional, Tuple
from sqlalchemy import select, func, delete
from sqlalchemy.orm import Session, joinedload
from fastapi import HTTPException, status

from app.models.models import Playlist, PlaylistSong, Song
from app.schemas.playlist import (
    PlaylistCreate,
    PlaylistUpdate,
    PlaylistResponse,
    PlaylistSongAdd,
    PlaylistSongItem,
)
from app.services.song_service import SongService


class PlaylistService:
    @classmethod
    def to_response(cls, playlist: Playlist, include_songs: bool = False) -> PlaylistResponse:
        song_count = len(playlist.playlist_songs) if playlist.playlist_songs is not None else 0
        songs_items = None
        if include_songs and playlist.playlist_songs is not None:
            songs_items = [
                PlaylistSongItem(
                    position=ps.position,
                    added_at=ps.added_at,
                    song=SongService.to_response(ps.song),
                )
                for ps in playlist.playlist_songs
            ]

        return PlaylistResponse(
            id=playlist.id,
            name=playlist.name,
            description=playlist.description,
            playlist_type=playlist.playlist_type if hasattr(playlist, "playlist_type") else "MANUAL",
            rules_json=playlist.rules_json if hasattr(playlist, "rules_json") else None,
            created_at=playlist.created_at,
            updated_at=playlist.updated_at,
            song_count=song_count,
            songs=songs_items,
        )

    @classmethod
    def create_playlist(cls, db: Session, data: PlaylistCreate) -> PlaylistResponse:
        playlist = Playlist(
            name=data.name.strip(),
            description=data.description.strip() if data.description else None,
            playlist_type=data.playlist_type or "MANUAL",
            rules_json=data.rules_json,
        )
        db.add(playlist)
        db.commit()
        db.refresh(playlist)
        return cls.to_response(playlist, include_songs=True)

    @classmethod
    def get_playlists(cls, db: Session, page: int = 1, limit: int = 50) -> Tuple[List[PlaylistResponse], int]:
        total = db.execute(select(func.count(Playlist.id))).scalar() or 0
        offset = (page - 1) * limit
        stmt = (
            select(Playlist)
            .options(joinedload(Playlist.playlist_songs))
            .order_by(Playlist.name.asc())
            .offset(offset)
            .limit(limit)
        )
        playlists = db.execute(stmt).unique().scalars().all()
        return [cls.to_response(p, include_songs=False) for p in playlists], total

    @classmethod
    def get_playlist_by_id(cls, db: Session, playlist_id: int) -> PlaylistResponse:
        playlist = (
            db.execute(
                select(Playlist)
                .options(
                    joinedload(Playlist.playlist_songs)
                    .joinedload(PlaylistSong.song)
                    .joinedload(Song.artist),
                    joinedload(Playlist.playlist_songs)
                    .joinedload(PlaylistSong.song)
                    .joinedload(Song.album),
                    joinedload(Playlist.playlist_songs)
                    .joinedload(PlaylistSong.song)
                    .joinedload(Song.genres),
                    joinedload(Playlist.playlist_songs)
                    .joinedload(PlaylistSong.song)
                    .joinedload(Song.moods),
                    joinedload(Playlist.playlist_songs)
                    .joinedload(PlaylistSong.song)
                    .joinedload(Song.favorite),
                )
                .where(Playlist.id == playlist_id)
            )
            .unique()
            .scalar_one_or_none()
        )
        if not playlist:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Playlist {playlist_id} not found.")
        return cls.to_response(playlist, include_songs=True)

    @classmethod
    def update_playlist(cls, db: Session, playlist_id: int, data: PlaylistUpdate) -> PlaylistResponse:
        playlist = db.execute(select(Playlist).where(Playlist.id == playlist_id)).scalar_one_or_none()
        if not playlist:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Playlist {playlist_id} not found.")

        if data.name is not None:
            playlist.name = data.name.strip()
        if data.description is not None:
            playlist.description = data.description.strip() if data.description else None
        if data.playlist_type is not None:
            playlist.playlist_type = data.playlist_type
        if data.rules_json is not None:
            playlist.rules_json = data.rules_json

        db.commit()
        db.refresh(playlist)
        return cls.to_response(playlist, include_songs=False)

    @classmethod
    def delete_playlist(cls, db: Session, playlist_id: int) -> None:
        playlist = db.execute(select(Playlist).where(Playlist.id == playlist_id)).scalar_one_or_none()
        if not playlist:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Playlist {playlist_id} not found.")
        db.delete(playlist)
        db.commit()

    @classmethod
    def add_song_to_playlist(cls, db: Session, playlist_id: int, data: PlaylistSongAdd) -> PlaylistSongItem:
        # Check playlist
        playlist = db.execute(select(Playlist).where(Playlist.id == playlist_id)).scalar_one_or_none()
        if not playlist:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Playlist {playlist_id} not found.")

        # Check song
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

        # Check duplicate in playlist
        existing = db.execute(
            select(PlaylistSong).where(
                PlaylistSong.playlist_id == playlist_id, PlaylistSong.song_id == data.song_id
            )
        ).scalar_one_or_none()
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"Song {data.song_id} already exists in playlist {playlist_id}.",
            )

        # Determine position
        position = data.position
        if position is None:
            max_pos = db.execute(
                select(func.max(PlaylistSong.position)).where(PlaylistSong.playlist_id == playlist_id)
            ).scalar()
            position = (max_pos or 0) + 1

        association = PlaylistSong(
            playlist_id=playlist_id,
            song_id=data.song_id,
            position=position,
        )
        db.add(association)
        db.commit()
        db.refresh(association)

        return PlaylistSongItem(
            position=association.position,
            added_at=association.added_at,
            song=SongService.to_response(song),
        )

    @classmethod
    def remove_song_from_playlist(cls, db: Session, playlist_id: int, song_id: int) -> None:
        association = db.execute(
            select(PlaylistSong).where(
                PlaylistSong.playlist_id == playlist_id, PlaylistSong.song_id == song_id
            )
        ).scalar_one_or_none()
        if not association:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Song {song_id} is not in playlist {playlist_id}.",
            )
        db.delete(association)
        db.commit()
