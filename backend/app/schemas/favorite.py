from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.schemas.song import SongResponse


class FavoriteResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    song_id: int
    created_at: datetime
    song: SongResponse
