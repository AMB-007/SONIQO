from math import ceil
from fastapi import APIRouter, Depends, Query, status, Response
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.favorite import FavoriteResponse
from app.schemas.common import PaginatedResponse
from app.services.favorite_service import FavoriteService

router = APIRouter(prefix="/api/v1/favorites", tags=["Favorites"])


@router.get("", response_model=PaginatedResponse[FavoriteResponse])
def list_favorites(
    page: int = Query(1, ge=1, description="Page number"),
    limit: int = Query(50, ge=1, le=100, description="Items per page"),
    db: Session = Depends(get_db),
):
    """Retrieves paginated favorite tracks ordered by date added descending."""
    items, total = FavoriteService.get_favorites(db, page=page, limit=limit)
    total_pages = ceil(total / limit) if total > 0 else 0
    return PaginatedResponse(
        items=items,
        total=total,
        page=page,
        limit=limit,
        total_pages=total_pages,
    )


@router.put("/{song_id}", response_model=FavoriteResponse)
def add_favorite(song_id: int, db: Session = Depends(get_db)):
    """Marks a song as favorite. Operation is idempotent: calling multiple times
    returns the favorite without creating duplicate rows.
    """
    return FavoriteService.add_favorite(db, song_id)


@router.delete("/{song_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_favorite(song_id: int, db: Session = Depends(get_db)):
    """Removes a song from favorites."""
    FavoriteService.remove_favorite(db, song_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
