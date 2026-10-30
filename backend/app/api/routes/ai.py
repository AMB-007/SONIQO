import logging
from typing import Dict, Any, Optional
from fastapi import APIRouter, Depends, UploadFile, File, HTTPException, status
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.ai.service import AIService
from app.ai.schemas import (
    AIHealthResponse,
    AICapabilitiesResponse,
    DatasetValidationResponse,
    ExperimentalPredictRequest,
    ExperimentalPredictResponse,
    AudioAnalysisResponse,
)

logger = logging.getLogger("music_player_api.routes.ai")

router = APIRouter(prefix="/api/ai", tags=["AI Music Analysis"])


@router.get("/health", response_model=AIHealthResponse)
def get_ai_health():
    """Returns the operational health of the AI subsystem, model availability, and DSP engine."""
    return AIService.get_health()


@router.get("/capabilities", response_model=AICapabilitiesResponse)
def get_ai_capabilities():
    """Returns capabilities, supported formats, limits, and trained models of the AI subsystem."""
    return AIService.get_capabilities()


@router.post("/validate-dataset", response_model=DatasetValidationResponse)
def validate_dataset():
    """
    Validates the configured synthetic music dataset in the project root.
    Does not allow arbitrary file path inputs from the client.
    """
    try:
        return AIService.validate_configured_dataset()
    except Exception as e:
        logger.error("Dataset validation error: %s", e)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to validate dataset: {str(e)}",
        )


@router.post("/experimental/predict", response_model=ExperimentalPredictResponse)
def predict_experimental(request: ExperimentalPredictRequest):
    """
    Executes experimental predictions using the synthetic-trained models for genre, mood, and language.
    Results are explicitly flagged as SYNTHETIC_DATA_EXPERIMENT.
    """
    features = request.model_dump(exclude_none=True)
    return AIService.predict_experimental(features)


@router.post("/analyze-upload", response_model=AudioAnalysisResponse)
async def analyze_uploaded_audio(file: UploadFile = File(...)):
    """
    Safely uploads and analyzes a real audio file using Librosa DSP.
    Extracts physical acoustic waveform features (tempo, RMS energy, spectral centroid, MFCCs, chroma).
    Enforces a 25MB limit, server-side temporary naming, and immediate cleanup.
    """
    return await AIService.analyze_uploaded_audio(file)


@router.get("/reports/{task_name}")
def get_evaluation_report(task_name: str):
    """Retrieves the experimental evaluation report and metrics for a specific task (genre, mood, language)."""
    normalized_task = task_name.lower().strip()
    report = AIService.get_evaluation_report(normalized_task)
    if not report:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Evaluation report for task '{task_name}' not found. Ensure models have been trained.",
        )
    return report
