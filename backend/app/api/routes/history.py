from math import ceil
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.history import PlayHistoryCreate, PlayHistoryResponse
from app.schemas.common import PaginatedResponse
from app.services.history_service import HistoryService

router = APIRouter(prefix="/api/v1/history", tags=["History"])


@router.get("", response_model=PaginatedResponse[PlayHistoryResponse])
def get_playback_history(
    page: int = Query(1, ge=1, description="Page number"),
    limit: int = Query(50, ge=1, le=100, description="Items per page"),
    db: Session = Depends(get_db),
):
    """Retrieves paginated listening history ordered by most recent first."""
    items, total = HistoryService.get_history(db, page=page, limit=limit)
    total_pages = ceil(total / limit) if total > 0 else 0
    return PaginatedResponse(
        items=items,
        total=total,
        page=page,
        limit=limit,
        total_pages=total_pages,
    )


@router.post("", response_model=PlayHistoryResponse, status_code=status.HTTP_201_CREATED)
def record_playback_event(data: PlayHistoryCreate, db: Session = Depends(get_db)):
    """Records a playback event and updates the song's last_played_at timestamp."""
    return HistoryService.record_play(db, data)
