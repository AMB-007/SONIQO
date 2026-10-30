import logging
from typing import Dict, List, Tuple, Any, Optional
import pandas as pd
import numpy as np
from sklearn.compose import ColumnTransformer
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler, OneHotEncoder, LabelEncoder
from sklearn.impute import SimpleImputer
from sklearn.model_selection import train_test_split

from app.ai.config import TASKS_CONFIG

logger = logging.getLogger("music_player_api.ai.preprocessing")


class DataPreprocessor:
    """Handles feature selection, leak prevention, train/test splitting, and pipeline creation."""

    @classmethod
    def prepare_task_data(
        cls,
        df: pd.DataFrame,
        task_name: str,
        test_size: float = 0.15,
        val_size: float = 0.15,
        random_state: int = 42,
    ) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame, np.ndarray, np.ndarray, np.ndarray, LabelEncoder, List[str]]:
        """
        Extracts features and target for a task while strictly enforcing anti-leakage guards.
        Returns train, val, test splits with fitted LabelEncoder.
        """
        if task_name not in TASKS_CONFIG:
            raise ValueError(f"Unknown task: {task_name}. Available: {list(TASKS_CONFIG.keys())}")

        config = TASKS_CONFIG[task_name]
        target_col = config["target"]
        numeric_cols = [c for c in config["numeric_features"] if c in df.columns]
        categorical_cols = [c for c in config["categorical_features"] if c in df.columns]
        leakage_cols = config.get("leakage_forbidden_columns", [])

        # Strict Anti-Leakage Check
        for leak_col in leakage_cols:
            if leak_col in numeric_cols or leak_col in categorical_cols:
                raise ValueError(
                    f"CRITICAL TARGET LEAKAGE DETECTED! Forbidden column '{leak_col}' "
                    f"is included in feature set for task '{task_name}'."
                )

        feature_cols = numeric_cols + categorical_cols
        X = df[feature_cols].copy()
        y_raw = df[target_col].copy()

        # Encode target labels
        label_encoder = LabelEncoder()
        y = label_encoder.fit_transform(y_raw)
        classes = list(label_encoder.classes_)

        # Split: Train (1.0 - test_size - val_size), Val (val_size), Test (test_size)
        # First split into train_val and test (stratified)
        X_train_val, X_test, y_train_val, y_test = train_test_split(
            X, y, test_size=test_size, random_state=random_state, stratify=y
        )

        # Then split train_val into train and val (stratified)
        val_ratio_of_train_val = val_size / (1.0 - test_size)
        X_train, X_val, y_train, y_val = train_test_split(
            X_train_val,
            y_train_val,
            test_size=val_ratio_of_train_val,
            random_state=random_state,
            stratify=y_train_val,
        )

        logger.info(
            "Prepared task '%s': Train=%d, Val=%d, Test=%d, Classes=%d, Features=%d",
            task_name,
            len(X_train),
            len(X_val),
            len(X_test),
            len(classes),
            len(feature_cols),
        )

        return X_train, X_val, X_test, y_train, y_val, y_test, label_encoder, classes

    @classmethod
    def create_preprocessor_pipeline(
        cls, numeric_features: List[str], categorical_features: List[str]
    ) -> ColumnTransformer:
        """
        Creates a scikit-learn ColumnTransformer that scales numeric features
        and one-hot encodes categorical features with robust missing-value handling.
        """
        numeric_transformer = Pipeline(
            steps=[
                ("imputer", SimpleImputer(strategy="median")),
                ("scaler", StandardScaler()),
            ]
        )

        categorical_transformer = Pipeline(
            steps=[
                ("imputer", SimpleImputer(strategy="most_frequent")),
                ("encoder", OneHotEncoder(handle_unknown="ignore", sparse_output=False)),
            ]
        )

        preprocessor = ColumnTransformer(
            transformers=[
                ("num", numeric_transformer, numeric_features),
                ("cat", categorical_transformer, categorical_features),
            ],
            remainder="drop",
        )

        return preprocessor
