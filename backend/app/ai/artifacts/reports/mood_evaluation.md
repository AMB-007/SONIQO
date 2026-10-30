# MOOD Classification - Evaluation Report

> **MANDATORY SCIENTIFIC NOTICE:**
> These results measure performance on synthetic data generated using artificial feature-label relationships. They do not establish predictive accuracy on real music.

## 1. Summary
- **Model:** RandomForestClassifier (100 trees, depth=16)
- **Task:** mood
- **Test Samples:** 3000
- **Total Classes:** 15
- **Training Duration:** 0.52s

## 2. Experimental Metrics (Synthetic Dataset)
| Metric | Model Performance | Baseline (Most Frequent) | Improvement |
| :--- | :--- | :--- | :--- |
| **Accuracy** | 42.37% | 12.03% | +30.34% |
| **Macro F1** | 0.2993 | 0.0143 | +0.2850 |
| **Macro Precision** | 0.3631 | N/A | N/A |
| **Macro Recall** | 0.3330 | N/A | N/A |
| **Weighted F1** | 0.3559 | N/A | N/A |

## 3. Per-Class Metrics Sample
| Class | Precision | Recall | F1-Score | Support |
| :--- | :--- | :--- | :--- | :--- |
| `Angry` | 0.568 | 0.602 | 0.584 | 118.0 |
| `Energetic` | 0.619 | 0.833 | 0.710 | 293.0 |
| `Epic` | 0.143 | 0.009 | 0.018 | 106.0 |
| `Fearful/Tense` | 0.551 | 0.386 | 0.454 | 70.0 |
| `Focused` | 0.313 | 0.276 | 0.293 | 257.0 |
| `Happy` | 0.428 | 0.740 | 0.543 | 331.0 |
| `Hopeful` | 0.384 | 0.155 | 0.221 | 213.0 |
| `Mysterious` | 0.448 | 0.111 | 0.178 | 117.0 |
| `Neutral/Background` | 0.444 | 0.024 | 0.046 | 166.0 |
| `Playful` | 0.200 | 0.010 | 0.018 | 104.0 |
| `Relaxed` | 0.385 | 0.731 | 0.505 | 361.0 |
| `Romantic` | 0.317 | 0.507 | 0.390 | 302.0 |
| `Sad` | 0.445 | 0.602 | 0.512 | 236.0 |
| `Sensual` | 0.000 | 0.000 | 0.000 | 118.0 |
| `Spiritual` | 0.200 | 0.010 | 0.018 | 208.0 |

## 4. Known Limitations
1. **Synthetic Data Artifacts:** Correlations in this synthetic dataset are rule-generated. The models learned these synthetic functions rather than acoustic signatures.
2. **Real Audio Incompatibility:** Features calculated by audio DSP libraries (e.g. Librosa) represent physical sound waves and do NOT match the distribution of these synthetic columns.
