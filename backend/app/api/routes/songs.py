from math import ceil
from typing import Optional
from fastapi import APIRouter, Depends, Query, status, Response
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.song import SongCreate, SongUpdate, SongResponse
from app.schemas.common import PaginatedResponse
from app.services.song_service import SongService

router = APIRouter(prefix="/api/v1/songs", tags=["Songs"])


@router.get("", response_model=PaginatedResponse[SongResponse])
def list_songs(
    q: Optional[str] = Query(None, description="Search term matching title, artist, or album"),
    artist_id: Optional[int] = Query(None, description="Filter by artist ID"),
    album_id: Optional[int] = Query(None, description="Filter by album ID"),
    genre: Optional[str] = Query(None, description="Filter by genre name"),
    mood: Optional[str] = Query(None, description="Filter by mood name"),
    language: Optional[str] = Query(None, description="Filter by language name (e.g. English, Malayalam, Hindi, Tamil)"),
    sort_by: Optional[str] = Query(None, description="Sort order: title, artist, album, date_added, duration, play_count"),
    is_available: Optional[bool] = Query(None, description="Filter by file availability"),
    page: int = Query(1, ge=1, description="Page number"),
    limit: int = Query(20, ge=1, le=100, description="Items per page"),
    db: Session = Depends(get_db),
):
    """Retrieves paginated songs with optional filtering, language categorization, and full-text search."""
    items, total = SongService.get_songs(
        db=db,
        query=q,
        artist_id=artist_id,
        album_id=album_id,
        genre=genre,
        mood=mood,
        language=language,
        sort_by=sort_by,
        is_available=is_available,
        page=page,
        limit=limit,
    )
    total_pages = ceil(total / limit) if total > 0 else 0
    return PaginatedResponse(
        items=items,
        total=total,
        page=page,
        limit=limit,
        total_pages=total_pages,
    )


@router.get("/{song_id}", response_model=SongResponse)
def get_song(song_id: int, db: Session = Depends(get_db)):
    """Retrieves detailed metadata for a single song by its ID."""
    song = SongService.get_song_by_id(db, song_id)
    if not song:
        from fastapi import HTTPException
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song with id {song_id} not found.")
    return song


@router.post("", response_model=SongResponse, status_code=status.HTTP_201_CREATED)
def create_song(data: SongCreate, db: Session = Depends(get_db)):
    """Registers metadata for an imported local audio file.
    Does not copy binary data; detects duplicates via normalized file path.
    """
    return SongService.create_song(db, data)


@router.patch("/{song_id}", response_model=SongResponse)
def update_song(song_id: int, data: SongUpdate, db: Session = Depends(get_db)):
    """Updates editable metadata, tags, or file availability status for a song."""
    return SongService.update_song(db, song_id, data)


@router.delete("/{song_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_song(
    song_id: int,
    force: bool = Query(False, description="Force permanent deletion even if referenced by playlists/favorites"),
    db: Session = Depends(get_db),
):
    """Deletes a song record from the library.
    If force=false and the song is in active playlists or favorites, returns 409 Conflict
    to prevent accidental deletion of user curated playlists.
    """
    SongService.delete_song(db, song_id, force=force)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
