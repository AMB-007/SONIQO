from math import ceil
from typing import List, Optional
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.library import (
    LibraryCollectionsResponse,
    SmartPlaylistRules,
    ImportedLocationCreate,
    ImportedLocationResponse,
    BulkSongCreateRequest,
    BulkSongCreateResponse,
    BulkSongUpdateRequest,
    BulkSongUpdateResponse,
)
from app.schemas.song import SongResponse
from app.schemas.common import PaginatedResponse
from app.services.library_service import LibraryService

router = APIRouter(prefix="/api/v1/library", tags=["Library & Smart Collections"])


@router.get("/collections", response_model=LibraryCollectionsResponse)
def get_library_collections(db: Session = Depends(get_db)):
    """Retrieves live dynamic song counts across languages, moods, genres, artists, and smart collections."""
    return LibraryService.get_collections_summary(db)


@router.post("/smart-playlists/evaluate", response_model=PaginatedResponse[SongResponse])
def evaluate_smart_playlist(
    rules: SmartPlaylistRules,
    page: int = Query(1, ge=1, description="Page number"),
    limit: int = Query(50, ge=1, le=200, description="Items per page"),
    db: Session = Depends(get_db),
):
    """Dynamically evaluates rule-based criteria for smart playlists without raw SQL execution."""
    items, total = LibraryService.evaluate_smart_rules(db=db, rules=rules, page=page, limit=limit)
    total_pages = ceil(total / limit) if total > 0 else 0
    return PaginatedResponse(
        items=items,
        total=total,
        page=page,
        limit=limit,
        total_pages=total_pages,
    )


@router.get("/locations", response_model=List[ImportedLocationResponse])
def list_imported_locations(db: Session = Depends(get_db)):
    """Lists registered library folder locations for rescanning."""
    return LibraryService.get_locations(db)


@router.post("/locations", response_model=ImportedLocationResponse, status_code=status.HTTP_201_CREATED)
def register_imported_location(
    data: ImportedLocationCreate,
    db: Session = Depends(get_db),
):
    """Registers or updates a local folder path in the library catalog."""
    return LibraryService.register_location(db, data)


@router.post("/songs/bulk", response_model=BulkSongCreateResponse, status_code=status.HTTP_201_CREATED)
def bulk_create_songs(
    data: BulkSongCreateRequest,
    db: Session = Depends(get_db),
):
    """Bulk registers multiple imported audio tracks in a single atomic transaction.
    Performs batch deduplication, cached artist/album resolution, and eliminates N+1 queries.
    """
    return LibraryService.bulk_create_songs(db, data)


@router.post("/songs/bulk-update", response_model=BulkSongUpdateResponse)
def bulk_update_songs(
    data: BulkSongUpdateRequest,
    db: Session = Depends(get_db),
):
    """Bulk updates language classification and tags for selected songs."""
    return LibraryService.bulk_update_songs(db, data)

