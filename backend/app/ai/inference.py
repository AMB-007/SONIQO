import logging
from pathlib import Path
from typing import Dict, Any, List, Optional
import pandas as pd
import numpy as np
import joblib

from app.ai.config import (
    MODELS_DIR,
    TASKS_CONFIG,
    SYNTHETIC_DATA_DISCLAIMER,
)

logger = logging.getLogger("music_player_api.ai.inference")


class ModelInferenceEngine:
    """Loads trained pipeline artifacts and performs validated inference."""

    _cached_models: Dict[str, Dict[str, Any]] = {}

    @classmethod
    def load_model(cls, task_name: str) -> Optional[Dict[str, Any]]:
        """Loads and caches a model pipeline bundle from disk."""
        if task_name in cls._cached_models:
            return cls._cached_models[task_name]

        if task_name not in TASKS_CONFIG:
            raise ValueError(f"Unknown task: {task_name}")

        cfg = TASKS_CONFIG[task_name]
        artifact_path = MODELS_DIR / cfg["model_filename"]

        if not artifact_path.exists():
            logger.warning("Model artifact for '%s' not found at %s", task_name, artifact_path)
            return None

        try:
            bundle = joblib.load(artifact_path)
            cls._cached_models[task_name] = bundle
            logger.info("Successfully loaded model bundle for task '%s'", task_name)
            return bundle
        except Exception as e:
            logger.error("Failed to load model bundle %s: %s", artifact_path, e)
            return None

    @classmethod
    def is_task_available(cls, task_name: str) -> bool:
        """Checks if the model for a task is trained and available on disk."""
        if task_name not in TASKS_CONFIG:
            return False
        artifact_path = MODELS_DIR / TASKS_CONFIG[task_name]["model_filename"]
        return artifact_path.exists()

    @classmethod
    def predict_task(cls, task_name: str, input_features: Dict[str, Any]) -> Dict[str, Any]:
        """
        Executes inference for a specific task using the fitted scikit-learn Pipeline.
        """
        bundle = cls.load_model(task_name)
        if bundle is None:
            return {
                "status": "unavailable",
                "error": f"Model for task '{task_name}' has not been trained or artifact is missing.",
                "provenance": "NONE",
            }

        pipeline = bundle["pipeline"]
        label_encoder = bundle["label_encoder"]
        classes = bundle["classes"]
        numeric_features = bundle["numeric_features"]
        categorical_features = bundle["categorical_features"]

        # Build single-row DataFrame for pipeline input
        row_dict = {}
        for num_col in numeric_features:
            val = input_features.get(num_col)
            try:
                row_dict[num_col] = float(val) if val is not None else np.nan
            except (ValueError, TypeError):
                row_dict[num_col] = np.nan

        for cat_col in categorical_features:
            val = input_features.get(cat_col)
            row_dict[cat_col] = str(val) if val is not None else "Unknown"

        df_input = pd.DataFrame([row_dict])

        try:
            # Predict
            pred_idx = pipeline.predict(df_input)[0]
            pred_label = label_encoder.inverse_transform([pred_idx])[0]

            # Probabilities if available
            top_scores: List[Dict[str, Any]] = []
            confidence_score: Optional[float] = None

            if hasattr(pipeline, "predict_proba"):
                probs = pipeline.predict_proba(df_input)[0]
                confidence_score = float(np.max(probs))

                # Top-5 ranking
                top_indices = np.argsort(probs)[::-1][:5]
                for idx in top_indices:
                    top_scores.append(
                        {
                            "label": str(classes[idx]),
                            "score": round(float(probs[idx]), 4),
                        }
                    )

            return {
                "status": "success",
                "task": task_name,
                "prediction": str(pred_label),
                "confidence_score": round(confidence_score, 4) if confidence_score is not None else None,
                "top_predictions": top_scores,
                "model_version": bundle.get("version", "1.0.0-synthetic"),
                "provenance": "SYNTHETIC_DATA_EXPERIMENT",
                "disclaimer": SYNTHETIC_DATA_DISCLAIMER,
            }
        except Exception as e:
            logger.error("Inference execution error for task '%s': %s", task_name, e)
            return {
                "status": "error",
                "task": task_name,
                "error": f"Inference execution failed: {str(e)}",
                "provenance": "NONE",
            }

    @classmethod
    def predict_experimental(cls, input_features: Dict[str, Any]) -> Dict[str, Any]:
        """
        Runs full experimental synthetic-data prediction across genre, mood, and language.
        """
        genre_result = cls.predict_task("genre", input_features)
        mood_result = cls.predict_task("mood", input_features)
        language_result = cls.predict_task("language", input_features)

        return {
            "status": "success",
            "genre_prediction": genre_result,
            "mood_prediction": mood_result,
            "language_prediction": {
                **language_result,
                "scientific_caveat": (
                    "Audio-like acoustic metadata alone cannot reliably determine language without "
                    "lyrics transcription or singing voice recognition. This prediction is strictly experimental."
                ),
            },
            "overall_provenance": "SYNTHETIC_DATA_EXPERIMENT",
            "disclaimer": SYNTHETIC_DATA_DISCLAIMER,
        }
