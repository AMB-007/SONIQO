import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI, Request, status
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from fastapi.exceptions import RequestValidationError

from app.core.config import settings
from app.db.connection import engine
from app.api.routes import health, songs, playlists, favorites, history, metadata, ai, library

# Configure logging
logging.basicConfig(
    level=logging.INFO if not settings.API_DEBUG else logging.DEBUG,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("music_player_api")


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager."""
    logger.info("Initializing Cross-Platform Music Player API...")
    logger.info("Target Database: %s at %s:%s", settings.MYSQL_DATABASE, settings.MYSQL_HOST, settings.MYSQL_PORT)
    yield
    logger.info("Shutting down API. Disposing database connection pool...")
    if engine:
        engine.dispose()


app = FastAPI(
    title="Cross-Platform Music Player API",
    description=(
        "Secure REST API backend for the Windows and Android cross-platform Music Player. "
        "Provides normalized endpoints for local library metadata, playlists, favorites, "
        "history tracking, and genre/mood metadata."
    ),
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    openapi_url="/openapi.json",
    lifespan=lifespan,
)

# CORS configuration restricted to configured development origins
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Exception handler for unhandled errors: prevents leaking stack traces or SQL details
@app.exception_handler(Exception)
async def unhandled_exception_handler(request: Request, exc: Exception):
    logger.error("Unhandled exception processing %s %s: %s", request.method, request.url.path, str(exc), exc_info=True)
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={"detail": "An internal server error occurred. Please contact administrator."},
    )


# Register all API routes
app.include_router(health.router)
app.include_router(songs.router)
app.include_router(playlists.router)
app.include_router(favorites.router)
app.include_router(history.router)
app.include_router(metadata.router)
app.include_router(ai.router)
app.include_router(library.router)


@app.get("/", include_in_schema=False)
def root():
    return {
        "app": "Cross-Platform Music Player API",
        "version": "1.0.0",
        "docs": "/docs",
        "health": "/health",
    }
