import json
import logging
from pathlib import Path
from typing import Dict, Any, List, Optional
import numpy as np
from sklearn.metrics import (
    accuracy_score,
    precision_recall_fscore_support,
    classification_report,
    confusion_matrix,
)

from app.ai.config import REPORTS_DIR, SYNTHETIC_DATA_DISCLAIMER

logger = logging.getLogger("music_player_api.ai.evaluation")


class ModelEvaluator:
    """Evaluates classification models and compiles reports with baseline comparisons."""

    @classmethod
    def evaluate_model(
        cls,
        task_name: str,
        model_name: str,
        y_true: np.ndarray,
        y_pred: np.ndarray,
        classes: List[str],
        baseline_pred: Optional[np.ndarray] = None,
        duration_seconds: float = 0.0,
    ) -> Dict[str, Any]:
        """Calculates comprehensive classification metrics and confusion matrix."""
        acc = float(accuracy_score(y_true, y_pred))
        macro_p, macro_r, macro_f1, _ = precision_recall_fscore_support(
            y_true, y_pred, average="macro", zero_division=0
        )
        weighted_p, weighted_r, weighted_f1, _ = precision_recall_fscore_support(
            y_true, y_pred, average="weighted", zero_division=0
        )

        class_rep = classification_report(
            y_true,
            y_pred,
            target_names=classes,
            output_dict=True,
            zero_division=0,
        )

        cm = confusion_matrix(y_true, y_pred)

        baseline_metrics = None
        if baseline_pred is not None:
            b_acc = float(accuracy_score(y_true, baseline_pred))
            b_p, b_r, b_f1, _ = precision_recall_fscore_support(
                y_true, baseline_pred, average="macro", zero_division=0
            )
            baseline_metrics = {
                "algorithm": "DummyClassifier (most_frequent)",
                "accuracy": round(b_acc, 4),
                "macro_f1": round(float(b_f1), 4),
            }

        report: Dict[str, Any] = {
            "task_name": task_name,
            "model_name": model_name,
            "training_duration_seconds": round(duration_seconds, 2),
            "test_sample_count": len(y_true),
            "class_count": len(classes),
            "classes": classes,
            "metrics": {
                "accuracy": round(acc, 4),
                "macro_precision": round(float(macro_p), 4),
                "macro_recall": round(float(macro_r), 4),
                "macro_f1": round(float(macro_f1), 4),
                "weighted_f1": round(float(weighted_f1), 4),
            },
            "baseline_comparison": baseline_metrics,
            "per_class_report": class_rep,
            "confusion_matrix": cm.tolist(),
            "disclaimer": SYNTHETIC_DATA_DISCLAIMER,
        }

        return report

    @classmethod
    def save_evaluation_report(
        cls, report: Dict[str, Any], output_filename: str
    ) -> Path:
        """Saves JSON and Markdown evaluation reports."""
        REPORTS_DIR.mkdir(parents=True, exist_ok=True)
        json_path = REPORTS_DIR / output_filename
        md_path = REPORTS_DIR / output_filename.replace(".json", ".md")

        with open(json_path, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2)

        md_content = cls._generate_markdown_report(report)
        with open(md_path, "w", encoding="utf-8") as f:
            f.write(md_content)

        logger.info("Saved evaluation report to %s and %s", json_path, md_path)
        return json_path

    @classmethod
    def _generate_markdown_report(cls, report: Dict[str, Any]) -> str:
        metrics = report["metrics"]
        base = report.get("baseline_comparison")
        task = report["task_name"].upper()

        md = f"""# {task} Classification - Evaluation Report

> **MANDATORY SCIENTIFIC NOTICE:**
> {report['disclaimer']}

## 1. Summary
- **Model:** {report['model_name']}
- **Task:** {report['task_name']}
- **Test Samples:** {report['test_sample_count']}
- **Total Classes:** {report['class_count']}
- **Training Duration:** {report['training_duration_seconds']}s

## 2. Experimental Metrics (Synthetic Dataset)
| Metric | Model Performance | Baseline (Most Frequent) | Improvement |
| :--- | :--- | :--- | :--- |
| **Accuracy** | {metrics['accuracy'] * 100:.2f}% | {base['accuracy'] * 100 if base else 0:.2f}% | +{(metrics['accuracy'] - (base['accuracy'] if base else 0)) * 100:.2f}% |
| **Macro F1** | {metrics['macro_f1']:.4f} | {base['macro_f1'] if base else 0:.4f} | +{(metrics['macro_f1'] - (base['macro_f1'] if base else 0)):.4f} |
| **Macro Precision** | {metrics['macro_precision']:.4f} | N/A | N/A |
| **Macro Recall** | {metrics['macro_recall']:.4f} | N/A | N/A |
| **Weighted F1** | {metrics['weighted_f1']:.4f} | N/A | N/A |

## 3. Per-Class Metrics Sample
| Class | Precision | Recall | F1-Score | Support |
| :--- | :--- | :--- | :--- | :--- |
"""
        for cls_name, vals in report.get("per_class_report", {}).items():
            if isinstance(vals, dict) and "f1-score" in vals and cls_name not in ["macro avg", "weighted avg"]:
                md += f"| `{cls_name}` | {vals['precision']:.3f} | {vals['recall']:.3f} | {vals['f1-score']:.3f} | {vals['support']} |\n"

        md += f"""
## 4. Known Limitations
1. **Synthetic Data Artifacts:** Correlations in this synthetic dataset are rule-generated. The models learned these synthetic functions rather than acoustic signatures.
2. **Real Audio Incompatibility:** Features calculated by audio DSP libraries (e.g. Librosa) represent physical sound waves and do NOT match the distribution of these synthetic columns.
"""
        return md
