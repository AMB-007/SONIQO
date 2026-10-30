# GENRE Classification - Evaluation Report

> **MANDATORY SCIENTIFIC NOTICE:**
> These results measure performance on synthetic data generated using artificial feature-label relationships. They do not establish predictive accuracy on real music.

## 1. Summary
- **Model:** RandomForestClassifier (100 trees, depth=16)
- **Task:** genre
- **Test Samples:** 3000
- **Total Classes:** 22
- **Training Duration:** 0.51s

## 2. Experimental Metrics (Synthetic Dataset)
| Metric | Model Performance | Baseline (Most Frequent) | Improvement |
| :--- | :--- | :--- | :--- |
| **Accuracy** | 11.27% | 11.97% | +-0.70% |
| **Macro F1** | 0.0196 | 0.0097 | +0.0099 |
| **Macro Precision** | 0.0252 | N/A | N/A |
| **Macro Recall** | 0.0455 | N/A | N/A |
| **Weighted F1** | 0.0416 | N/A | N/A |

## 3. Per-Class Metrics Sample
| Class | Precision | Recall | F1-Score | Support |
| :--- | :--- | :--- | :--- | :--- |
| `Acoustic/Singer-Songwriter` | 0.000 | 0.000 | 0.000 | 109.0 |
| `Ambient/New Age` | 0.000 | 0.000 | 0.000 | 120.0 |
| `Blues` | 0.000 | 0.000 | 0.000 | 62.0 |
| `Children's Music` | 0.000 | 0.000 | 0.000 | 31.0 |
| `Classical` | 0.000 | 0.000 | 0.000 | 148.0 |
| `Comedy/Novelty` | 0.000 | 0.000 | 0.000 | 15.0 |
| `Country` | 0.000 | 0.000 | 0.000 | 75.0 |
| `Devotional/Spiritual` | 0.045 | 0.006 | 0.010 | 181.0 |
| `Electronic` | 0.059 | 0.014 | 0.023 | 209.0 |
| `Experimental` | 0.000 | 0.000 | 0.000 | 42.0 |
| `Folk/Traditional` | 0.045 | 0.010 | 0.016 | 206.0 |
| `Hip-Hop/Rap` | 0.072 | 0.046 | 0.056 | 241.0 |
| `Jazz` | 0.000 | 0.000 | 0.000 | 102.0 |
| `Latin` | 0.000 | 0.000 | 0.000 | 124.0 |
| `Metal` | 0.000 | 0.000 | 0.000 | 99.0 |
| `Pop` | 0.121 | 0.841 | 0.211 | 359.0 |
| `Punk` | 0.000 | 0.000 | 0.000 | 56.0 |
| `R&B/Soul` | 0.148 | 0.038 | 0.060 | 211.0 |
| `Reggae/Ska` | 0.000 | 0.000 | 0.000 | 80.0 |
| `Rock` | 0.065 | 0.046 | 0.054 | 240.0 |
| `Soundtrack/Score` | 0.000 | 0.000 | 0.000 | 169.0 |
| `World/Fusion` | 0.000 | 0.000 | 0.000 | 121.0 |

## 4. Known Limitations
1. **Synthetic Data Artifacts:** Correlations in this synthetic dataset are rule-generated. The models learned these synthetic functions rather than acoustic signatures.
2. **Real Audio Incompatibility:** Features calculated by audio DSP libraries (e.g. Librosa) represent physical sound waves and do NOT match the distribution of these synthetic columns.
