from typing import List
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.metadata import GenreResponse, MoodResponse, SongMetadataResponse, SongMetadataUpdate
from app.services.metadata_service import MetadataService

router = APIRouter(tags=["Metadata"])


@router.get("/api/v1/metadata/genres", response_model=List[GenreResponse])
def list_genres(db: Session = Depends(get_db)):
    """Retrieves all distinct genres registered across the music library."""
    return MetadataService.get_genres(db)


@router.get("/api/v1/metadata/moods", response_model=List[MoodResponse])
def list_moods(db: Session = Depends(get_db)):
    """Retrieves all distinct moods registered across the music library."""
    return MetadataService.get_moods(db)


@router.get("/api/v1/songs/{song_id}/metadata", response_model=SongMetadataResponse)
def get_song_metadata(song_id: int, db: Session = Depends(get_db)):
    """Retrieves extended metadata, genres, moods, language, and confidence scores for a song."""
    return MetadataService.get_song_metadata(db, song_id)


@router.patch("/api/v1/songs/{song_id}/metadata", response_model=SongMetadataResponse)
def update_song_metadata(song_id: int, data: SongMetadataUpdate, db: Session = Depends(get_db)):
    """Updates extended metadata attributes for a song."""
    return MetadataService.update_song_metadata(db, song_id, data)
