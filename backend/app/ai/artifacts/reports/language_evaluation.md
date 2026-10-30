# LANGUAGE Classification - Evaluation Report

> **MANDATORY SCIENTIFIC NOTICE:**
> These results measure performance on synthetic data generated using artificial feature-label relationships. They do not establish predictive accuracy on real music.

## 1. Summary
- **Model:** RandomForestClassifier (100 trees, depth=16)
- **Task:** language
- **Test Samples:** 3000
- **Total Classes:** 22
- **Training Duration:** 0.52s

## 2. Experimental Metrics (Synthetic Dataset)
| Metric | Model Performance | Baseline (Most Frequent) | Improvement |
| :--- | :--- | :--- | :--- |
| **Accuracy** | 14.60% | 15.80% | +-1.20% |
| **Macro F1** | 0.0196 | 0.0124 | +0.0072 |
| **Macro Precision** | 0.0373 | N/A | N/A |
| **Macro Recall** | 0.0439 | N/A | N/A |
| **Weighted F1** | 0.0600 | N/A | N/A |

## 3. Per-Class Metrics Sample
| Class | Precision | Recall | F1-Score | Support |
| :--- | :--- | :--- | :--- | :--- |
| `Arabic` | 0.000 | 0.000 | 0.000 | 73.0 |
| `Assamese` | 0.000 | 0.000 | 0.000 | 26.0 |
| `Bengali` | 0.000 | 0.000 | 0.000 | 106.0 |
| `English` | 0.158 | 0.806 | 0.264 | 474.0 |
| `French` | 0.000 | 0.000 | 0.000 | 71.0 |
| `Gujarati` | 0.000 | 0.000 | 0.000 | 55.0 |
| `Hindi` | 0.091 | 0.126 | 0.106 | 380.0 |
| `Instrumental/No Lyrics` | 0.333 | 0.010 | 0.020 | 197.0 |
| `Japanese` | 0.000 | 0.000 | 0.000 | 50.0 |
| `Kannada` | 0.000 | 0.000 | 0.000 | 135.0 |
| `Korean` | 0.000 | 0.000 | 0.000 | 68.0 |
| `Malayalam` | 0.167 | 0.019 | 0.034 | 266.0 |
| `Mandarin Chinese` | 0.000 | 0.000 | 0.000 | 56.0 |
| `Marathi` | 0.000 | 0.000 | 0.000 | 65.0 |
| `Odia` | 0.000 | 0.000 | 0.000 | 38.0 |
| `Other/Multilingual` | 0.000 | 0.000 | 0.000 | 167.0 |
| `Portuguese` | 0.000 | 0.000 | 0.000 | 42.0 |
| `Punjabi` | 0.000 | 0.000 | 0.000 | 106.0 |
| `Spanish` | 0.000 | 0.000 | 0.000 | 134.0 |
| `Tamil` | 0.071 | 0.004 | 0.008 | 239.0 |
| `Telugu` | 0.000 | 0.000 | 0.000 | 184.0 |
| `Urdu` | 0.000 | 0.000 | 0.000 | 68.0 |

## 4. Known Limitations
1. **Synthetic Data Artifacts:** Correlations in this synthetic dataset are rule-generated. The models learned these synthetic functions rather than acoustic signatures.
2. **Real Audio Incompatibility:** Features calculated by audio DSP libraries (e.g. Librosa) represent physical sound waves and do NOT match the distribution of these synthetic columns.
