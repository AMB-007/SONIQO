import time
import json
import logging
from datetime import datetime, timezone
from pathlib import Path
from typing import Dict, Any, Optional
import pandas as pd
import joblib

from sklearn.pipeline import Pipeline
from sklearn.dummy import DummyClassifier
from sklearn.ensemble import RandomForestClassifier

from app.ai.config import (
    DEFAULT_DATASET_PATH,
    MODELS_DIR,
    TASKS_CONFIG,
    SYNTHETIC_DATA_DISCLAIMER,
)
from app.ai.dataset_validator import DatasetValidator
from app.ai.preprocessing import DataPreprocessor
from app.ai.evaluation import ModelEvaluator

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger("music_player_api.ai.train_models")


class ModelTrainer:
    """Trains, evaluates, and packages synthetic music classification models."""

    def __init__(self, dataset_path: Optional[Path] = None, random_state: int = 42):
        self.dataset_path = Path(dataset_path) if dataset_path else DEFAULT_DATASET_PATH
        self.random_state = random_state

    def train_task(self, df: pd.DataFrame, task_name: str) -> Dict[str, Any]:
        """Trains baseline and main model for a specific task and saves artifacts."""
        if task_name not in TASKS_CONFIG:
            raise ValueError(f"Task '{task_name}' is not supported.")

        cfg = TASKS_CONFIG[task_name]
        logger.info("==================================================")
        logger.info("Starting training for task: %s", task_name.upper())

        # 1. Prepare data splits with anti-leakage checks
        X_train, X_val, X_test, y_train, y_val, y_test, label_encoder, classes = (
            DataPreprocessor.prepare_task_data(
                df, task_name, test_size=0.15, val_size=0.15, random_state=self.random_state
            )
        )

        numeric_features = [c for c in cfg["numeric_features"] if c in X_train.columns]
        categorical_features = [c for c in cfg["categorical_features"] if c in X_train.columns]

        # 2. Train Dummy Baseline
        logger.info("Fitting baseline DummyClassifier for %s...", task_name)
        dummy_clf = DummyClassifier(strategy="most_frequent")
        dummy_clf.fit(X_train, y_train)
        baseline_test_pred = dummy_clf.predict(X_test)

        # 3. Create full end-to-end Pipeline
        preprocessor = DataPreprocessor.create_preprocessor_pipeline(
            numeric_features=numeric_features,
            categorical_features=categorical_features,
        )

        classifier = RandomForestClassifier(
            n_estimators=100,
            max_depth=16,
            random_state=self.random_state,
            n_jobs=-1,
        )

        full_pipeline = Pipeline(
            steps=[
                ("preprocessor", preprocessor),
                ("classifier", classifier),
            ]
        )

        # 4. Fit Pipeline strictly on training data
        start_time = time.time()
        logger.info("Fitting RandomForest pipeline for %s...", task_name)
        full_pipeline.fit(X_train, y_train)
        training_duration = time.time() - start_time
        logger.info("Training completed in %.2fs", training_duration)

        # 5. Evaluate on Validation Set
        val_pred = full_pipeline.predict(X_val)
        val_acc = (val_pred == y_val).mean()
        logger.info("Validation accuracy: %.4f", val_acc)

        # 6. Evaluate on Test Set
        test_pred = full_pipeline.predict(X_test)

        eval_report = ModelEvaluator.evaluate_model(
            task_name=task_name,
            model_name=f"RandomForestClassifier (100 trees, depth=16)",
            y_true=y_test,
            y_pred=test_pred,
            classes=classes,
            baseline_pred=baseline_test_pred,
            duration_seconds=training_duration,
        )

        # Save evaluation report
        ModelEvaluator.save_evaluation_report(eval_report, cfg["report_filename"])

        # 7. Package and save model artifacts
        MODELS_DIR.mkdir(parents=True, exist_ok=True)
        model_artifact_path = MODELS_DIR / cfg["model_filename"]
        metadata_path = MODELS_DIR / cfg["metadata_filename"]

        artifact_bundle = {
            "pipeline": full_pipeline,
            "label_encoder": label_encoder,
            "classes": classes,
            "numeric_features": numeric_features,
            "categorical_features": categorical_features,
            "task_name": task_name,
            "version": "1.0.0-synthetic",
            "trained_at": datetime.now(timezone.utc).isoformat(),
            "disclaimer": SYNTHETIC_DATA_DISCLAIMER,
        }

        joblib.dump(artifact_bundle, model_artifact_path, compress=3)
        logger.info("Saved pipeline bundle to %s", model_artifact_path)

        metadata = {
            "task_name": task_name,
            "version": "1.0.0-synthetic",
            "model_type": "RandomForestClassifier",
            "artifact_file": cfg["model_filename"],
            "trained_at": datetime.now(timezone.utc).isoformat(),
            "training_duration_seconds": round(training_duration, 2),
            "input_features": {
                "numeric": numeric_features,
                "categorical": categorical_features,
            },
            "classes": classes,
            "metrics": eval_report["metrics"],
            "baseline_metrics": eval_report.get("baseline_comparison"),
            "disclaimer": SYNTHETIC_DATA_DISCLAIMER,
        }

        with open(metadata_path, "w", encoding="utf-8") as f:
            json.dump(metadata, f, indent=2)
        logger.info("Saved model metadata to %s", metadata_path)

        return metadata

    def train_all(self) -> Dict[str, Any]:
        """Validates dataset and trains all 3 target models."""
        logger.info("Loading dataset from %s...", self.dataset_path)
        validator = DatasetValidator(self.dataset_path)
        df = validator.load_dataset()
        validation_report = validator.validate(df)
        validator.save_reports(validation_report)

        results = {}
        for task_name in TASKS_CONFIG.keys():
            results[task_name] = self.train_task(df, task_name)

        logger.info("All model training tasks completed successfully.")
        return results


if __name__ == "__main__":
    trainer = ModelTrainer()
    summary = trainer.train_all()
    print("Training summary completed for all tasks.")
