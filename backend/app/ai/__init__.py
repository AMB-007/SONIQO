"""AI Music Analysis and Preprocessing Subsystem."""

from app.ai.config import (
    DEFAULT_DATASET_PATH,
    ARTIFACTS_DIR,
    MODELS_DIR,
    REPORTS_DIR,
    TASKS_CONFIG,
    SYNTHETIC_DATA_DISCLAIMER,
)
from app.ai.dataset_validator import DatasetValidator
from app.ai.preprocessing import DataPreprocessor
from app.ai.train_models import ModelTrainer
from app.ai.evaluation import ModelEvaluator
from app.ai.feature_extractor import AudioFeatureExtractor
from app.ai.inference import ModelInferenceEngine
from app.ai.service import AIService

__all__ = [
    "DEFAULT_DATASET_PATH",
    "ARTIFACTS_DIR",
    "MODELS_DIR",
    "REPORTS_DIR",
    "TASKS_CONFIG",
    "SYNTHETIC_DATA_DISCLAIMER",
    "DatasetValidator",
    "DataPreprocessor",
    "ModelTrainer",
    "ModelEvaluator",
    "AudioFeatureExtractor",
    "ModelInferenceEngine",
    "AIService",
]
