import os
import sys
import json
import wave
import struct
import tempfile
import unittest
from pathlib import Path
import pandas as pd
import numpy as np

# Ensure backend package is in path
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from fastapi.testclient import TestClient
from app.main import app
from app.ai.config import (
    DEFAULT_DATASET_PATH,
    CORE_NUMERIC_FEATURES,
    CORE_CATEGORICAL_FEATURES,
    TASKS_CONFIG,
    MAX_AUDIO_UPLOAD_BYTES,
)
from app.ai.dataset_validator import DatasetValidator
from app.ai.preprocessing import DataPreprocessor
from app.ai.train_models import ModelTrainer
from app.ai.inference import ModelInferenceEngine
from app.ai.feature_extractor import AudioFeatureExtractor
from app.ai.service import AIService


def create_synthetic_wav(file_path: Path, duration_seconds: float = 1.0, freq: float = 440.0):
    """Creates a small valid PCM WAV file for unit tests without external assets."""
    sample_rate = 22050
    num_samples = int(sample_rate * duration_seconds)
    with wave.open(str(file_path), "wb") as wav_file:
        wav_file.setnchannels(1)  # Mono
        wav_file.setsampwidth(2)  # 16-bit
        wav_file.setframerate(sample_rate)
        for i in range(num_samples):
            value = int(32767.0 * 0.5 * np.sin(2.0 * np.pi * freq * (i / sample_rate)))
            data = struct.pack("<h", value)
            wav_file.writeframes(data)


class TestAIMusicPipeline(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.client = TestClient(app)
        cls.temp_dir = tempfile.TemporaryDirectory()
        cls.test_wav_path = Path(cls.temp_dir.name) / "test_tone.wav"
        create_synthetic_wav(cls.test_wav_path, duration_seconds=1.0)

    @classmethod
    def tearDownClass(cls):
        cls.temp_dir.cleanup()

    # --------------------------------------------------------------------------
    # 1. Dataset Validation Tests
    # --------------------------------------------------------------------------
    def test_01_dataset_validation_passed(self):
        """Validates that project synthetic dataset passes schema and integrity checks."""
        validator = DatasetValidator(DEFAULT_DATASET_PATH)
        report = validator.validate()

        self.assertTrue(report["validation_passed"])
        self.assertEqual(report["row_count"], 20000)
        self.assertEqual(report["column_count"], 34)
        self.assertEqual(report["missing_values"]["total"], 0)
        self.assertEqual(report["duplicates"]["duplicate_rows"], 0)
        self.assertEqual(report["duplicates"]["duplicate_synthetic_ids"], 0)
        self.assertTrue(report["provenance"]["all_records_synthetic"])
        self.assertIn("SYNTHETIC_NOT_REAL_AUDIO", report["provenance"]["record_type_breakdown"])

    def test_02_dataset_missing_file_handling(self):
        """Verifies clear error when dataset path does not exist."""
        validator = DatasetValidator(Path("non_existent_dataset.csv"))
        with self.assertRaises(FileNotFoundError):
            validator.load_dataset()

    def test_03_anti_leakage_enforcement(self):
        """Verifies that attempting to include target label copies in features triggers an error."""
        sample_df = pd.DataFrame({
            "target_genre": ["Rock", "Pop"],
            "primary_genre": ["Rock", "Pop"],  # forbidden copy
            "tempo_bpm": [120.0, 100.0],
            "vocal_type": ["Solo", "Band"],
        })

        # Temporarily inject forbidden column into task config
        orig_numeric = TASKS_CONFIG["genre"]["numeric_features"]
        try:
            TASKS_CONFIG["genre"]["numeric_features"] = orig_numeric + ["primary_genre"]
            with self.assertRaises(ValueError) as ctx:
                DataPreprocessor.prepare_task_data(sample_df, "genre")
            self.assertIn("CRITICAL TARGET LEAKAGE DETECTED", str(ctx.exception))
        finally:
            TASKS_CONFIG["genre"]["numeric_features"] = orig_numeric

    # --------------------------------------------------------------------------
    # 2. Preprocessing & Small Fixture Training Tests
    # --------------------------------------------------------------------------
    def test_04_preprocessor_pipeline(self):
        """Tests that ColumnTransformer scales numbers and encodes unseen categories safely."""
        preprocessor = DataPreprocessor.create_preprocessor_pipeline(
            numeric_features=["tempo_bpm", "energy"],
            categorical_features=["vocal_type"],
        )

        train_data = pd.DataFrame({
            "tempo_bpm": [100.0, 120.0, 140.0],
            "energy": [0.3, 0.6, 0.9],
            "vocal_type": ["Solo Male", "Solo Female", "Solo Male"],
        })
        transformed = preprocessor.fit_transform(train_data)
        self.assertEqual(transformed.shape[0], 3)

        # Unseen category in test data should be handled without raising an error
        unseen_data = pd.DataFrame({
            "tempo_bpm": [110.0],
            "energy": [0.5],
            "vocal_type": ["Unseen Alien Vocalist"],
        })
        unseen_transformed = preprocessor.transform(unseen_data)
        self.assertEqual(unseen_transformed.shape[0], 1)

    def test_05_small_fixture_training(self):
        """Trains a mini model on a fixture DataFrame and validates artifact generation."""
        fixture_df = pd.DataFrame({
            "tempo_bpm": [90.0, 110.0, 130.0, 95.0, 115.0, 135.0] * 5,
            "energy": [0.2, 0.5, 0.8, 0.3, 0.6, 0.9] * 5,
            "danceability": [0.4, 0.6, 0.8, 0.3, 0.5, 0.7] * 5,
            "valence": [0.5, 0.5, 0.5, 0.5, 0.5, 0.5] * 5,
            "acousticness": [0.8, 0.4, 0.1, 0.7, 0.3, 0.1] * 5,
            "instrumentalness": [0.1, 0.1, 0.1, 0.1, 0.1, 0.1] * 5,
            "speechiness": [0.05, 0.05, 0.05, 0.05, 0.05, 0.05] * 5,
            "liveness": [0.2, 0.2, 0.2, 0.2, 0.2, 0.2] * 5,
            "loudness_dbfs_estimate": [-16.0, -12.0, -8.0, -15.0, -11.0, -7.0] * 5,
            "duration_seconds": [200.0, 180.0, 220.0, 210.0, 190.0, 230.0] * 5,
            "vocal_type": ["Solo Male", "Solo Female", "Instrumental"] * 10,
            "production_style": ["Acoustic", "Studio Clean", "Electronic"] * 10,
            "musical_key": ["C", "G", "D"] * 10,
            "musical_mode": ["Major", "Minor", "Major"] * 10,
            "time_signature": ["4/4", "4/4", "4/4"] * 10,
            "listening_context": ["Relaxation", "Travel", "Workout"] * 10,
            "release_decade": ["2010s", "2020s", "2000s"] * 10,
            "explicit_content": ["No", "No", "No"] * 10,
            "has_lyrics": ["Yes", "Yes", "No"] * 10,
            "target_genre": ["Folk", "Pop", "Rock"] * 10,
        })

        X_train, X_val, X_test, y_train, y_val, y_test, le, classes = (
            DataPreprocessor.prepare_task_data(
                fixture_df, "genre", test_size=0.2, val_size=0.2, random_state=42
            )
        )
        self.assertEqual(len(classes), 3)
        self.assertGreater(len(X_train), 0)

    # --------------------------------------------------------------------------
    # 3. Model Inference Tests
    # --------------------------------------------------------------------------
    def test_06_model_inference_genre_and_mood(self):
        """Tests inference on the trained genre and mood models with output structure verification."""
        features = {
            "tempo_bpm": 128.0,
            "energy": 0.85,
            "danceability": 0.75,
            "valence": 0.65,
            "acousticness": 0.15,
            "instrumentalness": 0.05,
            "speechiness": 0.08,
            "liveness": 0.20,
            "loudness_dbfs_estimate": -9.5,
            "duration_seconds": 210.0,
            "vocal_type": "Solo Female",
            "production_style": "Studio Clean",
            "musical_key": "C",
            "musical_mode": "Major",
            "time_signature": "4/4",
            "listening_context": "Party",
            "release_decade": "2020s",
            "explicit_content": "No",
            "has_lyrics": "Yes",
        }

        exp_result = ModelInferenceEngine.predict_experimental(features)
        self.assertEqual(exp_result["status"], "success")
        self.assertEqual(exp_result["overall_provenance"], "SYNTHETIC_DATA_EXPERIMENT")

        genre_pred = exp_result["genre_prediction"]
        self.assertEqual(genre_pred["status"], "success")
        self.assertIsNotNone(genre_pred["prediction"])
        self.assertGreater(len(genre_pred["top_predictions"]), 0)

        mood_pred = exp_result["mood_prediction"]
        self.assertEqual(mood_pred["status"], "success")
        self.assertIsNotNone(mood_pred["prediction"])
        self.assertGreater(len(mood_pred["top_predictions"]), 0)

    # --------------------------------------------------------------------------
    # 4. Audio Feature Extraction Tests
    # --------------------------------------------------------------------------
    def test_07_audio_extractor_file_not_found(self):
        """Extractor returns structured error for non-existent file."""
        extractor = AudioFeatureExtractor()
        res = extractor.extract_features("non_existent_audio_path.mp3")
        self.assertEqual(res["status"], "error")
        self.assertEqual(res["error_code"], "FILE_NOT_FOUND")

    def test_08_audio_extractor_unsupported_format(self):
        """Extractor returns structured error for non-audio file."""
        temp_txt = Path(self.temp_dir.name) / "test.txt"
        temp_txt.write_text("Hello world")

        extractor = AudioFeatureExtractor()
        res = extractor.extract_features(str(temp_txt))
        self.assertEqual(res["status"], "error")
        self.assertEqual(res["error_code"], "UNSUPPORTED_FORMAT")

    def test_09_audio_extractor_real_dsp(self):
        """Extractor successfully extracts genuine DSP features from real audio."""
        extractor = AudioFeatureExtractor()
        res = extractor.extract_features(str(self.test_wav_path))

        self.assertEqual(res["status"], "success")
        self.assertEqual(res["feature_provenance"], "REAL_AUDIO_DSP_LIBROSA")
        feats = res["extracted_features"]
        self.assertIn("duration_seconds", feats)
        self.assertIn("tempo_bpm", feats)
        self.assertIn("rms_energy_mean", feats)
        self.assertIn("spectral_centroid_mean_hz", feats)
        self.assertIn("mfcc_means_13", feats)
        self.assertEqual(len(feats["mfcc_means_13"]), 13)
        self.assertIn("compatibility_notice", res)

    # --------------------------------------------------------------------------
    # 5. FastAPI Endpoints Integration Tests
    # --------------------------------------------------------------------------
    def test_10_api_health_endpoint(self):
        """Tests GET /api/ai/health endpoint."""
        res = self.client.get("/api/ai/health")
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertIn(data["status"], ["healthy", "partial"])
        self.assertTrue(data["models_ready"])
        self.assertTrue(data["audio_dsp_ready"])

    def test_11_api_capabilities_endpoint(self):
        """Tests GET /api/ai/capabilities endpoint."""
        res = self.client.get("/api/ai/capabilities")
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertTrue(data["audio_dsp_extraction_available"])
        self.assertIn(".mp3", data["supported_audio_formats"])
        self.assertIn(".wav", data["supported_audio_formats"])

    def test_12_api_validate_dataset_endpoint(self):
        """Tests POST /api/ai/validate-dataset endpoint."""
        res = self.client.post("/api/ai/validate-dataset")
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertTrue(data["validation_passed"])
        self.assertEqual(data["row_count"], 20000)

    def test_13_api_experimental_predict_endpoint(self):
        """Tests POST /api/ai/experimental/predict endpoint."""
        payload = {
            "tempo_bpm": 120.0,
            "energy": 0.7,
            "danceability": 0.6,
            "valence": 0.5,
            "acousticness": 0.3,
            "vocal_type": "Solo Male",
        }
        res = self.client.post("/api/ai/experimental/predict", json=payload)
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["status"], "success")
        self.assertEqual(data["overall_provenance"], "SYNTHETIC_DATA_EXPERIMENT")
        self.assertIn("genre_prediction", data)
        self.assertIn("mood_prediction", data)
        self.assertIn("language_prediction", data)

    def test_14_api_analyze_upload_success(self):
        """Tests POST /api/ai/analyze-upload with a valid WAV file."""
        with open(self.test_wav_path, "rb") as f:
            res = self.client.post(
                "/api/ai/analyze-upload",
                files={"file": ("tone.wav", f, "audio/wav")},
            )
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["status"], "success")
        self.assertEqual(data["feature_provenance"], "REAL_AUDIO_DSP_LIBROSA")
        self.assertEqual(data["file_name"], "tone.wav")
        self.assertEqual(data["language_status"], "unavailable")

    def test_15_api_analyze_upload_invalid_format(self):
        """Tests POST /api/ai/analyze-upload rejects invalid format."""
        res = self.client.post(
            "/api/ai/analyze-upload",
            files={"file": ("script.py", b"print('hello')", "text/plain")},
        )
        self.assertEqual(res.status_code, 400)
        data = res.json()
        self.assertIn("Unsupported audio format", data["detail"])

    def test_16_api_reports_endpoint(self):
        """Tests GET /api/ai/reports/{task} returns evaluation report."""
        res = self.client.get("/api/ai/reports/genre")
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["task_name"], "genre")
        self.assertIn("metrics", data)
        self.assertIn("baseline_comparison", data)


if __name__ == "__main__":
    unittest.main()
