from datetime import datetime
from typing import Optional
from pydantic import BaseModel, Field, ConfigDict
from app.schemas.song import SongResponse


class PlayHistoryCreate(BaseModel):
    song_id: int = Field(..., description="Song ID that was played")
    playback_position_ms: Optional[int] = Field(0, ge=0, description="Playback position reached in milliseconds")


class PlayHistoryResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    song_id: int
    played_at: datetime
    playback_position_ms: int
    song: SongResponse
