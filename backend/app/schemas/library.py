from datetime import datetime
from typing import List, Optional, Any, Dict
from pydantic import BaseModel, Field, ConfigDict
from app.schemas.song import SongCreate, SongResponse


class SmartRule(BaseModel):
    """Single rule evaluation criterion."""
    field: str = Field(..., description="Field to evaluate (language, mood, genre, artist, album, is_favorite, etc.)")
    operator: str = Field(..., description="Operator (equals, contains, not_equals, in, is_true, is_false, etc.)")
    value: Any = Field(..., description="Comparison value")


class SmartPlaylistRules(BaseModel):
    """Set of rules combined by logical operator."""
    operator: str = Field("AND", description="Logical combinator: 'AND' or 'OR'")
    rules: List[SmartRule] = Field(default_factory=list, description="List of criteria")


class LibraryCollectionItem(BaseModel):
    name: str
    count: int = 0
    extra: Optional[Dict[str, Any]] = None


class LibraryCollectionsResponse(BaseModel):
    languages: List[LibraryCollectionItem] = Field(default_factory=list)
    moods: List[LibraryCollectionItem] = Field(default_factory=list)
    genres: List[LibraryCollectionItem] = Field(default_factory=list)
    artists: List[LibraryCollectionItem] = Field(default_factory=list)
    albums: List[LibraryCollectionItem] = Field(default_factory=list)
    system_playlists: List[LibraryCollectionItem] = Field(default_factory=list)
    total_songs: int = 0


class ImportedLocationCreate(BaseModel):
    folder_path: str = Field(..., min_length=1, max_length=768)
    is_recursive: bool = True
    song_count: Optional[int] = 0


class ImportedLocationResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    folder_path: str
    is_recursive: bool
    song_count: int
    last_scanned_at: datetime
    created_at: datetime


class BulkSongCreateRequest(BaseModel):
    songs: List[SongCreate] = Field(..., description="List of songs to import in bulk")


class BulkSongCreateResponse(BaseModel):
    created_count: int
    skipped_count: int
    songs: List[SongResponse] = Field(default_factory=list)


class BulkSongUpdateRequest(BaseModel):
    song_ids: List[int] = Field(..., min_length=1, description="IDs of songs to update")
    language: Optional[str] = Field(None, max_length=64, description="Target language")
    language_verified: Optional[bool] = Field(None, description="Mark as verified")
    secondary_languages: Optional[str] = Field(None, max_length=255, description="Secondary languages")
    moods: Optional[List[str]] = Field(None, description="Moods to assign")
    genres: Optional[List[str]] = Field(None, description="Genres to assign")


class BulkSongUpdateResponse(BaseModel):
    updated_count: int
    affected_ids: List[int]

