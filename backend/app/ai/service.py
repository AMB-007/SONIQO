import os
import shutil
import tempfile
import logging
from pathlib import Path
from typing import Dict, Any, Optional
from datetime import datetime, timezone
from fastapi import UploadFile, HTTPException, status
from sqlalchemy.orm import Session

from app.ai.config import (
    DEFAULT_DATASET_PATH,
    REPORTS_DIR,
    TASKS_CONFIG,
    MAX_AUDIO_UPLOAD_BYTES,
    MAX_AUDIO_DURATION_SECONDS,
    ALLOWED_AUDIO_EXTENSIONS,
    SYNTHETIC_DATA_DISCLAIMER,
)
from app.ai.dataset_validator import DatasetValidator
from app.ai.inference import ModelInferenceEngine
from app.ai.feature_extractor import AudioFeatureExtractor, LIBROSA_AVAILABLE
from app.services.song_service import SongService
from app.models.models import Song, SongMetadata

logger = logging.getLogger("music_player_api.ai.service")


class AIService:
    """Core orchestrator connecting AI validation, training, inference, and audio DSP."""

    @classmethod
    def get_health(cls) -> Dict[str, Any]:
        """Returns health status of the AI subsystem."""
        models_ready = all(
            ModelInferenceEngine.is_task_available(task) for task in TASKS_CONFIG.keys()
        )
        return {
            "status": "healthy" if models_ready else "partial",
            "subsystem": "Music AI Analysis Subsystem",
            "version": "1.0.0",
            "models_ready": models_ready,
            "audio_dsp_ready": LIBROSA_AVAILABLE,
            "dataset_present": DEFAULT_DATASET_PATH.exists(),
        }

    @classmethod
    def get_capabilities(cls) -> Dict[str, Any]:
        """Returns capabilities and configuration of the AI subsystem."""
        return {
            "subsystem_version": "1.0.0",
            "trained_models": {
                task: ModelInferenceEngine.is_task_available(task)
                for task in TASKS_CONFIG.keys()
            },
            "audio_dsp_extraction_available": LIBROSA_AVAILABLE,
            "supported_audio_formats": sorted(list(ALLOWED_AUDIO_EXTENSIONS)),
            "max_upload_size_mb": round(MAX_AUDIO_UPLOAD_BYTES / (1024 * 1024), 1),
            "max_analysis_duration_seconds": float(MAX_AUDIO_DURATION_SECONDS),
            "disclaimer": SYNTHETIC_DATA_DISCLAIMER,
        }

    @classmethod
    def validate_configured_dataset(cls) -> Dict[str, Any]:
        """Validates the configured project synthetic dataset."""
        validator = DatasetValidator(DEFAULT_DATASET_PATH)
        report = validator.validate()
        validator.save_reports(report)
        return report

    @classmethod
    def predict_experimental(cls, features: Dict[str, Any]) -> Dict[str, Any]:
        """Executes experimental multi-task prediction."""
        return ModelInferenceEngine.predict_experimental(features)

    @classmethod
    def analyze_audio_path(cls, file_path: str) -> Dict[str, Any]:
        """Extracts DSP features from an accessible physical audio file."""
        extractor = AudioFeatureExtractor()
        result = extractor.extract_features(file_path)

        # Attach language disclaimer
        result["language_status"] = "unavailable"
        result["language_notice"] = (
            "Acoustic DSP waveform analysis cannot extract spoken lyrics or singing language. "
            "Language identification requires specialized lyrics transcription or voice models."
        )
        return result

    @classmethod
    async def analyze_uploaded_audio(cls, upload_file: UploadFile) -> Dict[str, Any]:
        """
        Safely receives an uploaded audio file, verifies size and extension,
        stores in a secure temporary file, runs extraction, and guarantees cleanup.
        """
        # Validate filename and extension
        filename = upload_file.filename or "unknown_audio.wav"
        ext = Path(filename).suffix.lower()

        if ext not in ALLOWED_AUDIO_EXTENSIONS:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Unsupported audio format '{ext}'. Allowed: {sorted(list(ALLOWED_AUDIO_EXTENSIONS))}",
            )

        # Create temporary file securely
        temp_file = tempfile.NamedTemporaryFile(suffix=ext, delete=False)
        temp_path = Path(temp_file.name)

        bytes_read = 0
        chunk_size = 1024 * 64  # 64 KB chunks

        try:
            while chunk := await upload_file.read(chunk_size):
                bytes_read += len(chunk)
                if bytes_read > MAX_AUDIO_UPLOAD_BYTES:
                    temp_file.close()
                    raise HTTPException(
                        status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                        detail=(
                            f"File size exceeds maximum allowed upload limit of "
                            f"{MAX_AUDIO_UPLOAD_BYTES / (1024 * 1024):.1f} MB."
                        ),
                    )
                temp_file.write(chunk)

            temp_file.flush()
            temp_file.close()

            # Execute feature extraction
            extractor = AudioFeatureExtractor()
            result = extractor.extract_features(str(temp_path))
            result["file_name"] = filename

            result["language_status"] = "unavailable"
            result["language_notice"] = (
                "Acoustic DSP waveform analysis cannot extract spoken lyrics or singing language. "
                "Language identification requires specialized lyrics transcription or voice models."
            )

            return result

        finally:
            # Guarantees temporary file removal immediately
            if temp_path.exists():
                try:
                    temp_path.unlink()
                except Exception as e:
                    logger.warning("Failed to delete temp file %s: %s", temp_path, e)

    @classmethod
    def get_evaluation_report(cls, task_name: str) -> Optional[Dict[str, Any]]:
        """Reads saved evaluation report JSON for a task."""
        if task_name not in TASKS_CONFIG:
            return None
        report_file = REPORTS_DIR / TASKS_CONFIG[task_name]["report_filename"]
        if not report_file.exists():
            return None
        import json
        with open(report_file, "r", encoding="utf-8") as f:
            return json.load(f)

    @classmethod
    def record_song_analysis(
        cls,
        db: Session,
        song_id: int,
        predicted_genres: Optional[list] = None,
        predicted_moods: Optional[list] = None,
        confidence_score: Optional[float] = None,
        metadata_source: str = "AI_DSP_ANALYSIS_V1",
    ) -> Song:
        """
        Safely records analysis results into MySQL without overwriting core audio properties.
        """
        song = db.query(Song).filter(Song.id == song_id).first()
        if not song:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"Song {song_id} not found.")

        meta = song.metadata_info
        if not meta:
            meta = SongMetadata(song_id=song.id)
            db.add(meta)

        meta.metadata_source = metadata_source
        meta.analyzed_at = datetime.now(timezone.utc)
        if confidence_score is not None:
            meta.confidence_score = confidence_score

        if predicted_genres:
            for g_name in predicted_genres:
                g = SongService.get_or_create_genre(db, g_name)
                if g not in song.genres:
                    song.genres.append(g)

        if predicted_moods:
            for m_name in predicted_moods:
                m = SongService.get_or_create_mood(db, m_name)
                if m not in song.moods:
                    song.moods.append(m)

        db.commit()
        db.refresh(song)
        return song
