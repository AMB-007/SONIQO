from datetime import datetime
from typing import Optional, List
from pydantic import BaseModel, Field, ConfigDict


class GenreResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str


class MoodResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str


class SongMetadataUpdate(BaseModel):
    language: Optional[str] = Field(None, max_length=64)
    language_verified: Optional[bool] = None
    secondary_languages: Optional[str] = Field(None, max_length=255)
    metadata_source: Optional[str] = Field("ID3", max_length=64)
    confidence_score: Optional[float] = Field(None, ge=0.0, le=1.0)
    genres: Optional[List[str]] = None
    moods: Optional[List[str]] = None


class SongMetadataResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    song_id: int
    language: Optional[str] = None
    language_verified: bool = False
    secondary_languages: Optional[str] = None
    metadata_source: str
    confidence_score: Optional[float] = None
    analyzed_at: Optional[datetime] = None
    updated_at: datetime
    genres: List[str] = Field(default_factory=list)
    moods: List[str] = Field(default_factory=list)
