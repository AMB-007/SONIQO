from app.schemas.common import (
    PaginatedResponse,
    MessageResponse,
    HealthResponse,
    DbHealthResponse,
)
from app.schemas.song import SongCreate, SongUpdate, SongResponse
from app.schemas.playlist import (
    PlaylistCreate,
    PlaylistUpdate,
    PlaylistResponse,
    PlaylistSongAdd,
    PlaylistSongItem,
)
from app.schemas.favorite import FavoriteResponse
from app.schemas.history import PlayHistoryCreate, PlayHistoryResponse
from app.schemas.metadata import (
    GenreResponse,
    MoodResponse,
    SongMetadataUpdate,
    SongMetadataResponse,
)

__all__ = [
    "PaginatedResponse",
    "MessageResponse",
    "HealthResponse",
    "DbHealthResponse",
    "SongCreate",
    "SongUpdate",
    "SongResponse",
    "PlaylistCreate",
    "PlaylistUpdate",
    "PlaylistResponse",
    "PlaylistSongAdd",
    "PlaylistSongItem",
    "FavoriteResponse",
    "PlayHistoryCreate",
    "PlayHistoryResponse",
    "GenreResponse",
    "MoodResponse",
    "SongMetadataUpdate",
    "SongMetadataResponse",
]
