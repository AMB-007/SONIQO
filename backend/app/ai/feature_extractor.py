import os
import logging
from pathlib import Path
from typing import Dict, Any, Optional
import numpy as np

from app.ai.config import (
    MAX_AUDIO_UPLOAD_BYTES,
    MAX_AUDIO_DURATION_SECONDS,
    AUDIO_SAMPLE_RATE,
    ALLOWED_AUDIO_EXTENSIONS,
)

logger = logging.getLogger("music_player_api.ai.feature_extractor")

# Check librosa availability
try:
    import librosa
    import soundfile
    LIBROSA_AVAILABLE = True
except ImportError:
    LIBROSA_AVAILABLE = False
    logger.warning("librosa or soundfile is not available in current environment.")


class AudioFeatureExtractor:
    """Extracts genuine physical acoustic DSP features from real audio files."""

    def __init__(
        self,
        sample_rate: int = AUDIO_SAMPLE_RATE,
        max_duration_seconds: float = MAX_AUDIO_DURATION_SECONDS,
        max_file_bytes: int = MAX_AUDIO_UPLOAD_BYTES,
    ):
        self.sample_rate = sample_rate
        self.max_duration_seconds = max_duration_seconds
        self.max_file_bytes = max_file_bytes

    def extract_features(self, file_path: str) -> Dict[str, Any]:
        """
        Safely extracts real measurable acoustic DSP features from an audio file.
        Returns a structured dictionary with status, measurements, and provenance.
        """
        path = Path(file_path)

        # 1. Verification of file existence and format
        if not path.exists():
            return {
                "status": "error",
                "error_code": "FILE_NOT_FOUND",
                "message": f"Audio file not found: {file_path}",
                "feature_provenance": "UNAVAILABLE",
            }

        ext = path.suffix.lower()
        if ext not in ALLOWED_AUDIO_EXTENSIONS:
            return {
                "status": "error",
                "error_code": "UNSUPPORTED_FORMAT",
                "message": f"Unsupported audio format '{ext}'. Supported: {sorted(list(ALLOWED_AUDIO_EXTENSIONS))}",
                "feature_provenance": "UNAVAILABLE",
            }

        # 2. File size safety guard
        file_size = path.stat().st_size
        if file_size > self.max_file_bytes:
            return {
                "status": "error",
                "error_code": "FILE_TOO_LARGE",
                "message": f"File size {file_size} exceeds maximum limit of {self.max_file_bytes} bytes",
                "feature_provenance": "UNAVAILABLE",
            }

        if file_size == 0:
            return {
                "status": "error",
                "error_code": "EMPTY_FILE",
                "message": "Audio file is 0 bytes.",
                "feature_provenance": "UNAVAILABLE",
            }

        if not LIBROSA_AVAILABLE:
            return {
                "status": "error",
                "error_code": "DSP_LIBRARY_UNAVAILABLE",
                "message": "Audio DSP libraries (librosa/soundfile) are not installed.",
                "feature_provenance": "UNAVAILABLE",
            }

        # 3. Audio decoding with duration cap
        try:
            # Load audio (capped at max_duration_seconds to prevent memory exhaustion)
            y, sr = librosa.load(
                str(path),
                sr=self.sample_rate,
                duration=self.max_duration_seconds,
                mono=True,
            )
        except Exception as e:
            logger.error("Failed to decode audio %s: %s", file_path, e)
            return {
                "status": "error",
                "error_code": "DECODING_FAILED",
                "message": f"Audio decoder failed to process file: {str(e)}",
                "feature_provenance": "UNAVAILABLE",
            }

        if len(y) == 0:
            return {
                "status": "error",
                "error_code": "EMPTY_AUDIO",
                "message": "Decoded audio signal contains 0 samples.",
                "feature_provenance": "UNAVAILABLE",
            }

        # 4. Extract measurable acoustic features
        try:
            duration = float(len(y) / sr)

            # RMS Energy
            rms = librosa.feature.rms(y=y)[0]
            rms_mean = float(np.mean(rms))
            rms_std = float(np.std(rms))
            rms_max = float(np.max(rms))

            # Zero-Crossing Rate
            zcr = librosa.feature.zero_crossing_rate(y)[0]
            zcr_mean = float(np.mean(zcr))
            zcr_std = float(np.std(zcr))

            # Spectral Centroid
            spectral_centroid = librosa.feature.spectral_centroid(y=y, sr=sr)[0]
            centroid_mean = float(np.mean(spectral_centroid))
            centroid_std = float(np.std(spectral_centroid))

            # Spectral Bandwidth
            spectral_bandwidth = librosa.feature.spectral_bandwidth(y=y, sr=sr)[0]
            bandwidth_mean = float(np.mean(spectral_bandwidth))
            bandwidth_std = float(np.std(spectral_bandwidth))

            # Spectral Rolloff
            spectral_rolloff = librosa.feature.spectral_rolloff(y=y, sr=sr)[0]
            rolloff_mean = float(np.mean(spectral_rolloff))
            rolloff_std = float(np.std(spectral_rolloff))

            # Tempo & Beats
            tempo_result = librosa.feature.tempo(y=y, sr=sr)
            tempo_bpm = float(tempo_result[0]) if len(tempo_result) > 0 else 0.0

            # 13 MFCCs
            mfcc = librosa.feature.mfcc(y=y, sr=sr, n_mfcc=13)
            mfcc_means = [float(np.mean(m)) for m in mfcc]
            mfcc_stds = [float(np.std(m)) for m in mfcc]

            # 12 Chroma features
            chroma = librosa.feature.chroma_stft(y=y, sr=sr)
            chroma_means = [float(np.mean(c)) for c in chroma]

            features = {
                "duration_seconds": round(duration, 2),
                "sample_rate": sr,
                "tempo_bpm": round(tempo_bpm, 1),
                "rms_energy_mean": round(rms_mean, 5),
                "rms_energy_std": round(rms_std, 5),
                "rms_energy_max": round(rms_max, 5),
                "zero_crossing_rate_mean": round(zcr_mean, 5),
                "zero_crossing_rate_std": round(zcr_std, 5),
                "spectral_centroid_mean_hz": round(centroid_mean, 2),
                "spectral_centroid_std_hz": round(centroid_std, 2),
                "spectral_bandwidth_mean_hz": round(bandwidth_mean, 2),
                "spectral_bandwidth_std_hz": round(bandwidth_std, 2),
                "spectral_rolloff_mean_hz": round(rolloff_mean, 2),
                "spectral_rolloff_std_hz": round(rolloff_std, 2),
                "mfcc_means_13": [round(m, 3) for m in mfcc_means],
                "mfcc_stds_13": [round(m, 3) for m in mfcc_stds],
                "chroma_means_12": [round(c, 3) for c in chroma_means],
            }

            return {
                "status": "success",
                "feature_provenance": "REAL_AUDIO_DSP_LIBROSA",
                "file_name": path.name,
                "file_format": ext.lstrip("."),
                "file_size_bytes": file_size,
                "analysis_duration_seconds": round(duration, 2),
                "is_truncated": duration >= self.max_duration_seconds,
                "extracted_features": features,
                "compatibility_notice": (
                    "These features represent genuine physical acoustic measurements computed from the audio waveform. "
                    "They cannot be directly substituted into the synthetic-metadata model without retraining on real audio."
                ),
            }

        except Exception as e:
            logger.error("Error during acoustic feature computation for %s: %s", file_path, e)
            return {
                "status": "error",
                "error_code": "FEATURE_COMPUTATION_ERROR",
                "message": f"Failed to compute acoustic features: {str(e)}",
                "feature_provenance": "UNAVAILABLE",
            }
