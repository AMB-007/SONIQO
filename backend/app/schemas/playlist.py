from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, Field, ConfigDict
from app.schemas.song import SongResponse


class PlaylistBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=255, description="Playlist title")
    description: Optional[str] = Field(None, description="Optional playlist description")
    playlist_type: Optional[str] = Field("MANUAL", max_length=16, description="MANUAL or SMART")
    rules_json: Optional[str] = Field(None, description="JSON-encoded filter rules for smart playlists")


class PlaylistCreate(PlaylistBase):
    pass


class PlaylistUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=255)
    description: Optional[str] = None
    playlist_type: Optional[str] = None
    rules_json: Optional[str] = None


class PlaylistSongAdd(BaseModel):
    song_id: int = Field(..., description="ID of the song to add")
    position: Optional[int] = Field(None, ge=1, description="Target 1-based order position")


class PlaylistSongItem(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    position: int
    added_at: datetime
    song: SongResponse


class PlaylistResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    description: Optional[str] = None
    playlist_type: str = "MANUAL"
    rules_json: Optional[str] = None
    created_at: datetime
    updated_at: datetime
    song_count: int = 0
    songs: Optional[List[PlaylistSongItem]] = None
