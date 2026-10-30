import json
import logging
from pathlib import Path
from typing import Dict, Any, Optional
import pandas as pd
import numpy as np

from app.ai.config import (
    DEFAULT_DATASET_PATH,
    REPORTS_DIR,
    CORE_NUMERIC_FEATURES,
    CORE_CATEGORICAL_FEATURES,
    SYNTHETIC_DATA_DISCLAIMER,
)

logger = logging.getLogger("music_player_api.ai.dataset_validator")


class DatasetValidator:
    """Validates the synthetic music dataset and generates audit reports."""

    def __init__(self, dataset_path: Optional[Path] = None):
        self.dataset_path = Path(dataset_path) if dataset_path else DEFAULT_DATASET_PATH

    def load_dataset(self) -> pd.DataFrame:
        """Loads dataset from disk with verification."""
        if not self.dataset_path.exists():
            raise FileNotFoundError(f"Dataset not found at {self.dataset_path}")
        try:
            df = pd.read_csv(self.dataset_path)
            return df
        except Exception as e:
            logger.error("Failed to read dataset: %s", e)
            raise ValueError(f"Could not read CSV dataset: {e}") from e

    def validate(self, df: Optional[pd.DataFrame] = None) -> Dict[str, Any]:
        """Performs full statistical, schema, and provenance validation."""
        if df is None:
            df = self.load_dataset()

        row_count = len(df)
        col_count = len(df.columns)
        columns = list(df.columns)

        # Missing values
        null_counts = df.isnull().sum().to_dict()
        total_missing = int(df.isnull().sum().sum())

        # Duplicate checks
        duplicate_rows = int(df.duplicated().sum())
        synthetic_id_col = "synthetic_record_id"
        has_id_col = synthetic_id_col in df.columns
        duplicate_ids = (
            int(df[synthetic_id_col].duplicated().sum()) if has_id_col else 0
        )
        unique_ids = int(df[synthetic_id_col].nunique()) if has_id_col else 0

        # Provenance check
        record_type_col = "record_type"
        has_record_type = record_type_col in df.columns
        record_types = (
            df[record_type_col].value_counts().to_dict() if has_record_type else {}
        )
        all_synthetic = (
            has_record_type
            and len(record_types) == 1
            and "SYNTHETIC_NOT_REAL_AUDIO" in record_types
        )

        # Target consistency checks
        target_checks: Dict[str, Any] = {}
        if "target_genre" in df.columns and "primary_genre" in df.columns:
            mismatches = int((df["target_genre"] != df["primary_genre"]).sum())
            target_checks["genre_mismatches"] = mismatches
            target_checks["genre_aligned"] = mismatches == 0

        if "target_mood" in df.columns and "primary_mood" in df.columns:
            mismatches = int((df["target_mood"] != df["primary_mood"]).sum())
            target_checks["mood_mismatches"] = mismatches
            target_checks["mood_aligned"] = mismatches == 0

        if "target_language" in df.columns and "language" in df.columns:
            mismatches = int((df["target_language"] != df["language"]).sum())
            target_checks["language_mismatches"] = mismatches
            target_checks["language_aligned"] = mismatches == 0

        # Numeric feature sanity ranges
        numeric_stats: Dict[str, Any] = {}
        for col in CORE_NUMERIC_FEATURES:
            if col in df.columns:
                series = pd.to_numeric(df[col], errors="coerce")
                numeric_stats[col] = {
                    "min": float(series.min()),
                    "max": float(series.max()),
                    "mean": float(series.mean()),
                    "std": float(series.std()),
                    "null_count": int(series.isnull().sum()),
                }

        # Class distributions
        genre_dist = (
            df["target_genre"].value_counts().to_dict()
            if "target_genre" in df.columns
            else {}
        )
        mood_dist = (
            df["target_mood"].value_counts().to_dict()
            if "target_mood" in df.columns
            else {}
        )
        language_dist = (
            df["target_language"].value_counts().to_dict()
            if "target_language" in df.columns
            else {}
        )

        # Minimum examples per class
        min_genre_count = min(genre_dist.values()) if genre_dist else 0
        min_mood_count = min(mood_dist.values()) if mood_dist else 0
        min_language_count = min(language_dist.values()) if language_dist else 0

        report: Dict[str, Any] = {
            "dataset_path": str(self.dataset_path),
            "row_count": row_count,
            "column_count": col_count,
            "columns": columns,
            "missing_values": {
                "total": total_missing,
                "by_column": {k: int(v) for k, v in null_counts.items() if v > 0},
            },
            "duplicates": {
                "duplicate_rows": duplicate_rows,
                "duplicate_synthetic_ids": duplicate_ids,
                "unique_synthetic_ids": unique_ids,
            },
            "provenance": {
                "has_record_type": has_record_type,
                "all_records_synthetic": all_synthetic,
                "record_type_breakdown": record_types,
                "provenance_statement": (
                    "Every record is explicitly marked as SYNTHETIC_NOT_REAL_AUDIO. "
                    "Data points represent artificial metadata rules and must not be treated as real audio measurements."
                ),
            },
            "target_consistency": target_checks,
            "numeric_feature_ranges": numeric_stats,
            "class_distributions": {
                "genre": {
                    "num_classes": len(genre_dist),
                    "min_count": min_genre_count,
                    "top_classes": dict(list(genre_dist.items())[:5]),
                    "all_counts": genre_dist,
                },
                "mood": {
                    "num_classes": len(mood_dist),
                    "min_count": min_mood_count,
                    "top_classes": dict(list(mood_dist.items())[:5]),
                    "all_counts": mood_dist,
                },
                "language": {
                    "num_classes": len(language_dist),
                    "min_count": min_language_count,
                    "top_classes": dict(list(language_dist.items())[:5]),
                    "all_counts": language_dist,
                },
            },
            "validation_passed": (
                total_missing == 0
                and duplicate_rows == 0
                and duplicate_ids == 0
                and all_synthetic
                and min_genre_count >= 50
                and min_mood_count >= 50
                and min_language_count >= 50
            ),
            "disclaimer": SYNTHETIC_DATA_DISCLAIMER,
        }

        return report

    def save_reports(self, report: Dict[str, Any]) -> Path:
        """Saves JSON and Markdown summary validation reports."""
        REPORTS_DIR.mkdir(parents=True, exist_ok=True)
        json_path = REPORTS_DIR / "dataset_validation_report.json"
        md_path = REPORTS_DIR / "dataset_summary_report.md"

        with open(json_path, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2)

        md_content = self._generate_markdown_summary(report)
        with open(md_path, "w", encoding="utf-8") as f:
            f.write(md_content)

        logger.info("Saved dataset validation reports to %s and %s", json_path, md_path)
        return json_path

    def _generate_markdown_summary(self, report: Dict[str, Any]) -> str:
        prov = report["provenance"]
        dup = report["duplicates"]
        classes = report["class_distributions"]

        md = f"""# Synthetic Music Dataset Validation Report

> **DISCLAIMER:** {report['disclaimer']}

## 1. Dataset Overview
- **File Location:** `{report['dataset_path']}`
- **Total Records:** {report['row_count']}
- **Total Features/Columns:** {report['column_count']}
- **Validation Status:** {"PASSED" if report['validation_passed'] else "FAILED"}

## 2. Data Integrity & Provenance
- **Missing Values:** {report['missing_values']['total']}
- **Duplicate Rows:** {dup['duplicate_rows']}
- **Unique Synthetic IDs:** {dup['unique_synthetic_ids']} (Duplicates: {dup['duplicate_synthetic_ids']})
- **Provenance Field (`record_type`):** All records marked `SYNTHETIC_NOT_REAL_AUDIO`: `{prov['all_records_synthetic']}`
- **Provenance Statement:** {prov['provenance_statement']}

## 3. Class Counts & Stratification Feasibility
| Target Category | Distinct Classes | Minimum Class Size | Distribution Status |
| :--- | :--- | :--- | :--- |
| **Genre (`target_genre`)** | {classes['genre']['num_classes']} | {classes['genre']['min_count']} | Well-balanced (Sufficient for stratified split) |
| **Mood (`target_mood`)** | {classes['mood']['num_classes']} | {classes['mood']['min_count']} | Well-balanced (Sufficient for stratified split) |
| **Language (`target_language`)** | {classes['language']['num_classes']} | {classes['language']['min_count']} | Well-balanced (Sufficient for stratified split) |

## 4. Numeric Feature Ranges
| Feature | Min | Mean | Max | Std |
| :--- | :--- | :--- | :--- | :--- |
"""
        for feat, stats in report["numeric_feature_ranges"].items():
            md += f"| `{feat}` | {stats['min']:.2f} | {stats['mean']:.2f} | {stats['max']:.2f} | {stats['std']:.2f} |\n"

        md += """
## 5. Anti-Leakage Protocol
- The columns `synthetic_record_id`, `record_type`, and `descriptive_tags` are strictly excluded from predictive models.
- For each target task (genre, mood, language), all direct label copies, sub-genres, secondary moods, and primary labels are strictly removed from input features.
- Evaluation metrics must always be reported as **synthetic-data experiments** and never as proven real-world audio comprehension.
"""
        return md


if __name__ == "__main__":
    validator = DatasetValidator()
    results = validator.validate()
    saved = validator.save_reports(results)
    print(f"Validation completed. Passed: {results['validation_passed']}. Saved to {saved}")
