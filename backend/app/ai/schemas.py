from typing import Dict, Any, List, Optional
from pydantic import BaseModel, Field


class ExperimentalPredictRequest(BaseModel):
    """Features provided for synthetic model experimental inference."""

    # Numeric features
    tempo_bpm: Optional[float] = Field(None, description="Tempo in beats per minute (e.g., 120.0)")
    energy: Optional[float] = Field(None, ge=0.0, le=1.0, description="Energy rating 0.0 to 1.0")
    danceability: Optional[float] = Field(None, ge=0.0, le=1.0, description="Danceability 0.0 to 1.0")
    valence: Optional[float] = Field(None, ge=0.0, le=1.0, description="Musical positiveness 0.0 to 1.0")
    acousticness: Optional[float] = Field(None, ge=0.0, le=1.0, description="Acousticness 0.0 to 1.0")
    instrumentalness: Optional[float] = Field(None, ge=0.0, le=1.0, description="Instrumentalness 0.0 to 1.0")
    speechiness: Optional[float] = Field(None, ge=0.0, le=1.0, description="Speechiness 0.0 to 1.0")
    liveness: Optional[float] = Field(None, ge=0.0, le=1.0, description="Liveness 0.0 to 1.0")
    loudness_dbfs_estimate: Optional[float] = Field(None, description="Loudness estimate in dBFS (e.g. -14.0)")
    duration_seconds: Optional[float] = Field(None, ge=0.0, description="Track duration in seconds")

    # Categorical features
    vocal_type: Optional[str] = Field("Unknown", description="Vocal type (Solo Female, Solo Male, Instrumental, etc.)")
    production_style: Optional[str] = Field("Unknown", description="Production style (Studio Clean, Lo-Fi, Live, Acoustic, etc.)")
    musical_key: Optional[str] = Field("Unknown", description="Musical key (C, D, F#, etc.)")
    musical_mode: Optional[str] = Field("Unknown", description="Musical mode (Major, Minor)")
    time_signature: Optional[str] = Field("4/4", description="Time signature (4/4, 3/4, 6/8, etc.)")
    listening_context: Optional[str] = Field("Unknown", description="Listening context (Party, Workout, Relaxation, etc.)")
    release_decade: Optional[str] = Field("Unknown", description="Release decade (2020s, 2010s, 2000s, etc.)")
    explicit_content: Optional[str] = Field("No", description="Explicit content flag (Yes, No, Unknown)")
    has_lyrics: Optional[str] = Field("Yes", description="Lyrics flag (Yes, No)")


class RankedPrediction(BaseModel):
    label: str
    score: float


class TaskPredictionResult(BaseModel):
    status: str
    task: str
    prediction: Optional[str] = None
    confidence_score: Optional[float] = None
    top_predictions: List[RankedPrediction] = []
    model_version: Optional[str] = None
    provenance: str
    disclaimer: str
    error: Optional[str] = None


class ExperimentalPredictResponse(BaseModel):
    status: str
    genre_prediction: TaskPredictionResult
    mood_prediction: TaskPredictionResult
    language_prediction: Dict[str, Any]
    overall_provenance: str
    disclaimer: str


class DatasetValidationResponse(BaseModel):
    dataset_path: str
    row_count: int
    column_count: int
    columns: List[str]
    missing_values: Dict[str, Any]
    duplicates: Dict[str, Any]
    provenance: Dict[str, Any]
    target_consistency: Dict[str, Any]
    numeric_feature_ranges: Dict[str, Any]
    class_distributions: Dict[str, Any]
    validation_passed: bool
    disclaimer: str


class AudioAnalysisResponse(BaseModel):
    status: str
    feature_provenance: str
    file_name: Optional[str] = None
    file_format: Optional[str] = None
    file_size_bytes: Optional[int] = None
    analysis_duration_seconds: Optional[float] = None
    extracted_features: Optional[Dict[str, Any]] = None
    language_status: str = "unavailable"
    language_notice: Optional[str] = (
        "Acoustic DSP waveform analysis cannot extract spoken lyrics or singing language. "
        "Language identification requires specialized lyrics transcription or voice models."
    )
    compatibility_notice: Optional[str] = (
        "Physical acoustic measurements cannot be directly substituted into the synthetic-metadata "
        "model without retraining on genuine audio."
    )
    error_code: Optional[str] = None
    message: Optional[str] = None


class AICapabilitiesResponse(BaseModel):
    subsystem_version: str
    trained_models: Dict[str, bool]
    audio_dsp_extraction_available: bool
    supported_audio_formats: List[str]
    max_upload_size_mb: float
    max_analysis_duration_seconds: float
    disclaimer: str


class AIHealthResponse(BaseModel):
    status: str
    subsystem: str
    version: str
    models_ready: bool
    audio_dsp_ready: bool
    dataset_present: bool
