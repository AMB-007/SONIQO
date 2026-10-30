import os
from pathlib import Path
from typing import Dict, List, Any

# Locate project root and paths
AI_DIR = Path(__file__).resolve().parent
BACKEND_DIR = AI_DIR.parent.parent
PROJECT_ROOT = BACKEND_DIR.parent

DEFAULT_DATASET_PATH = PROJECT_ROOT / "music_ai_synthetic_dataset_20000.csv"
ARTIFACTS_DIR = AI_DIR / "artifacts"
MODELS_DIR = ARTIFACTS_DIR / "models"
REPORTS_DIR = ARTIFACTS_DIR / "reports"

# Ensure directories exist
MODELS_DIR.mkdir(parents=True, exist_ok=True)
REPORTS_DIR.mkdir(parents=True, exist_ok=True)

# Audio safety and processing limits
MAX_AUDIO_UPLOAD_BYTES = 25 * 1024 * 1024  # 25 MB
MAX_AUDIO_DURATION_SECONDS = 300  # 5 minutes
AUDIO_SAMPLE_RATE = 22050
ALLOWED_AUDIO_EXTENSIONS = {".mp3", ".wav", ".ogg", ".flac", ".m4a"}

# Explicit feature definitions ensuring no target leakage
CORE_NUMERIC_FEATURES: List[str] = [
    "tempo_bpm",
    "energy",
    "danceability",
    "valence",
    "acousticness",
    "instrumentalness",
    "speechiness",
    "liveness",
    "loudness_dbfs_estimate",
    "duration_seconds",
]

CORE_CATEGORICAL_FEATURES: List[str] = [
    "vocal_type",
    "production_style",
    "musical_key",
    "musical_mode",
    "time_signature",
    "listening_context",
    "release_decade",
    "explicit_content",
    "has_lyrics",
]

# Task-specific configurations
TASKS_CONFIG: Dict[str, Dict[str, Any]] = {
    "genre": {
        "target": "target_genre",
        "numeric_features": CORE_NUMERIC_FEATURES,
        "categorical_features": CORE_CATEGORICAL_FEATURES,
        "leakage_forbidden_columns": [
            "primary_genre",
            "subgenre",
            "target_genre",
            "primary_mood",
            "secondary_mood",
            "target_mood",
            "language",
            "target_language",
            "descriptive_tags",
            "region_or_tradition",
            "synthetic_record_id",
            "record_type",
        ],
        "model_filename": "genre_pipeline.joblib",
        "metadata_filename": "genre_model_meta.json",
        "report_filename": "genre_evaluation.json",
    },
    "mood": {
        "target": "target_mood",
        "numeric_features": CORE_NUMERIC_FEATURES,
        "categorical_features": CORE_CATEGORICAL_FEATURES,
        "leakage_forbidden_columns": [
            "primary_mood",
            "secondary_mood",
            "target_mood",
            "primary_genre",
            "subgenre",
            "target_genre",
            "language",
            "target_language",
            "descriptive_tags",
            "region_or_tradition",
            "synthetic_record_id",
            "record_type",
        ],
        "model_filename": "mood_pipeline.joblib",
        "metadata_filename": "mood_model_meta.json",
        "report_filename": "mood_evaluation.json",
    },
    "language": {
        "target": "target_language",
        "numeric_features": CORE_NUMERIC_FEATURES,
        "categorical_features": CORE_CATEGORICAL_FEATURES,
        "leakage_forbidden_columns": [
            "language",
            "target_language",
            "primary_genre",
            "subgenre",
            "target_genre",
            "primary_mood",
            "secondary_mood",
            "target_mood",
            "descriptive_tags",
            "region_or_tradition",
            "synthetic_record_id",
            "record_type",
        ],
        "model_filename": "language_pipeline.joblib",
        "metadata_filename": "language_model_meta.json",
        "report_filename": "language_evaluation.json",
    },
}

SYNTHETIC_DATA_DISCLAIMER = (
    "These results measure performance on synthetic data generated using artificial "
    "feature-label relationships. They do not establish predictive accuracy on real music."
)
