from math import ceil
from fastapi import APIRouter, Depends, Query, status, Response
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.playlist import (
    PlaylistCreate,
    PlaylistUpdate,
    PlaylistResponse,
    PlaylistSongAdd,
    PlaylistSongItem,
)
from app.schemas.common import PaginatedResponse
from app.services.playlist_service import PlaylistService

router = APIRouter(prefix="/api/v1/playlists", tags=["Playlists"])


@router.get("", response_model=PaginatedResponse[PlaylistResponse])
def list_playlists(
    page: int = Query(1, ge=1, description="Page number"),
    limit: int = Query(50, ge=1, le=100, description="Items per page"),
    db: Session = Depends(get_db),
):
    """Retrieves paginated playlists."""
    items, total = PlaylistService.get_playlists(db, page=page, limit=limit)
    total_pages = ceil(total / limit) if total > 0 else 0
    return PaginatedResponse(
        items=items,
        total=total,
        page=page,
        limit=limit,
        total_pages=total_pages,
    )


@router.post("", response_model=PlaylistResponse, status_code=status.HTTP_201_CREATED)
def create_playlist(data: PlaylistCreate, db: Session = Depends(get_db)):
    """Creates a new playlist."""
    return PlaylistService.create_playlist(db, data)


@router.get("/{playlist_id}", response_model=PlaylistResponse)
def get_playlist(playlist_id: int, db: Session = Depends(get_db)):
    """Retrieves a playlist including all its tracks ordered by position."""
    return PlaylistService.get_playlist_by_id(db, playlist_id)


@router.patch("/{playlist_id}", response_model=PlaylistResponse)
def update_playlist(playlist_id: int, data: PlaylistUpdate, db: Session = Depends(get_db)):
    """Updates playlist title or description."""
    return PlaylistService.update_playlist(db, playlist_id, data)


@router.delete("/{playlist_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_playlist(playlist_id: int, db: Session = Depends(get_db)):
    """Deletes a playlist container and its song membership mappings."""
    PlaylistService.delete_playlist(db, playlist_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/{playlist_id}/songs", response_model=PlaylistSongItem, status_code=status.HTTP_201_CREATED)
def add_song_to_playlist(
    playlist_id: int, data: PlaylistSongAdd, db: Session = Depends(get_db)
):
    """Adds a song to the specified playlist. Prevents duplicate songs in the same playlist."""
    return PlaylistService.add_song_to_playlist(db, playlist_id, data)


@router.delete("/{playlist_id}/songs/{song_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_song_from_playlist(
    playlist_id: int, song_id: int, db: Session = Depends(get_db)
):
    """Removes a song from a playlist."""
    PlaylistService.remove_song_from_playlist(db, playlist_id, song_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
