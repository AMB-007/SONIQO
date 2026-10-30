from fastapi import APIRouter, status, Response
from app.schemas.common import HealthResponse, DbHealthResponse
from app.core.config import settings
from app.db.connection import check_db_health

router = APIRouter(tags=["Health"])


@router.get("/health", response_model=HealthResponse)
def get_health():
    """Liveness probe: verifies that the FastAPI application is running."""
    return HealthResponse(
        status="ok",
        app="Cross-Platform Music Player API",
        version="1.0.0",
    )


@router.get(
    "/health/db",
    response_model=DbHealthResponse,
    responses={
        200: {"description": "Database connection healthy"},
        503: {"description": "Database connection unavailable"},
    },
)
def get_db_health(response: Response):
    """Readiness probe: verifies MySQL server connectivity via SELECT 1."""
    is_connected = check_db_health()
    if is_connected:
        return DbHealthResponse(
            status="connected",
            database=settings.MYSQL_DATABASE,
            detail="MySQL Server connection healthy and operational.",
        )
    else:
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        return DbHealthResponse(
            status="disconnected",
            database=settings.MYSQL_DATABASE,
            detail="Unable to establish active connection to MySQL Server.",
        )
