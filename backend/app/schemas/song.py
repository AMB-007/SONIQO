from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, Field, ConfigDict


class SongBase(BaseModel):
    title: str = Field(..., min_length=1, max_length=255, description="Track title")
    file_path: str = Field(..., min_length=1, max_length=1024, description="Local physical file path")
    file_name: Optional[str] = Field(None, max_length=255, description="File name with extension")
    file_format: Optional[str] = Field("MP3", max_length=16, description="Audio format (e.g. MP3, FLAC, WAV)")
    file_size_bytes: Optional[int] = Field(None, ge=0, description="File size in bytes")
    duration_ms: Optional[int] = Field(0, ge=0, description="Duration in milliseconds")
    track_number: Optional[int] = Field(None, ge=0, description="Album track number")
    content_hash: Optional[str] = Field(None, max_length=64, description="SHA256/MD5 content hash")
    artwork_path: Optional[str] = Field(None, max_length=768, description="Persistent local album artwork cache file path")
    play_count: Optional[int] = Field(0, ge=0, description="Number of times played")
    source_type: Optional[str] = Field("LOCAL_FILE", max_length=32, description="Source type")


class SongCreate(SongBase):
    artist_name: Optional[str] = Field(None, max_length=255, description="Artist name")
    album_title: Optional[str] = Field(None, max_length=255, description="Album title")
    release_year: Optional[int] = Field(None, ge=1800, le=2100, description="Album release year")
    genres: Optional[List[str]] = Field(default_factory=list, description="Associated genre tags")
    moods: Optional[List[str]] = Field(default_factory=list, description="Associated mood tags")
    language: Optional[str] = Field(None, max_length=64, description="Audio language")
    language_verified: Optional[bool] = Field(False, description="Whether language was user-verified")
    secondary_languages: Optional[str] = Field(None, max_length=255, description="Secondary languages")


class SongUpdate(BaseModel):
    title: Optional[str] = Field(None, min_length=1, max_length=255)
    artist_name: Optional[str] = Field(None, max_length=255)
    album_title: Optional[str] = Field(None, max_length=255)
    track_number: Optional[int] = Field(None, ge=0)
    is_available: Optional[bool] = None
    genres: Optional[List[str]] = None
    moods: Optional[List[str]] = None
    language: Optional[str] = None
    language_verified: Optional[bool] = None
    secondary_languages: Optional[str] = None
    content_hash: Optional[str] = None
    artwork_path: Optional[str] = None
    play_count: Optional[int] = None


class SongResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    artist_id: Optional[int] = None
    artist_name: Optional[str] = None
    album_id: Optional[int] = None
    album_title: Optional[str] = None
    file_path: str
    file_name: str
    file_format: str
    file_size_bytes: Optional[int] = None
    duration_ms: int
    play_count: int = 0
    track_number: Optional[int] = None
    date_added: datetime
    last_played_at: Optional[datetime] = None
    is_available: bool
    source_type: str = "LOCAL_FILE"
    content_hash: Optional[str] = None
    artwork_path: Optional[str] = None
    genres: List[str] = Field(default_factory=list)
    moods: List[str] = Field(default_factory=list)
    language: Optional[str] = None
    language_verified: bool = False
    secondary_languages: Optional[str] = None
    is_favorite: bool = False
