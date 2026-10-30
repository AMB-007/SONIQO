# Synthetic Music Dataset Validation Report

> **DISCLAIMER:** These results measure performance on synthetic data generated using artificial feature-label relationships. They do not establish predictive accuracy on real music.

## 1. Dataset Overview
- **File Location:** `C:\Users\arjun\.gemini\antigravity-ide\scratch\SONIQO\music_ai_synthetic_dataset_20000.csv`
- **Total Records:** 20000
- **Total Features/Columns:** 34
- **Validation Status:** PASSED

## 2. Data Integrity & Provenance
- **Missing Values:** 0
- **Duplicate Rows:** 0
- **Unique Synthetic IDs:** 20000 (Duplicates: 0)
- **Provenance Field (`record_type`):** All records marked `SYNTHETIC_NOT_REAL_AUDIO`: `True`
- **Provenance Statement:** Every record is explicitly marked as SYNTHETIC_NOT_REAL_AUDIO. Data points represent artificial metadata rules and must not be treated as real audio measurements.

## 3. Class Counts & Stratification Feasibility
| Target Category | Distinct Classes | Minimum Class Size | Distribution Status |
| :--- | :--- | :--- | :--- |
| **Genre (`target_genre`)** | 22 | 100 | Well-balanced (Sufficient for stratified split) |
| **Mood (`target_mood`)** | 15 | 467 | Well-balanced (Sufficient for stratified split) |
| **Language (`target_language`)** | 22 | 171 | Well-balanced (Sufficient for stratified split) |

## 4. Numeric Feature Ranges
| Feature | Min | Mean | Max | Std |
| :--- | :--- | :--- | :--- | :--- |
| `tempo_bpm` | 35.00 | 100.50 | 201.40 | 27.98 |
| `energy` | 0.00 | 0.50 | 1.00 | 0.27 |
| `danceability` | 0.00 | 0.49 | 1.00 | 0.23 |
| `valence` | 0.00 | 0.57 | 1.00 | 0.22 |
| `acousticness` | 0.00 | 0.51 | 1.00 | 0.25 |
| `instrumentalness` | 0.00 | 0.18 | 0.85 | 0.14 |
| `speechiness` | 0.00 | 0.13 | 0.71 | 0.11 |
| `liveness` | 0.00 | 0.20 | 0.82 | 0.14 |
| `loudness_dbfs_estimate` | -34.69 | -15.99 | 0.00 | 5.79 |
| `duration_seconds` | 30.00 | 209.96 | 438.00 | 55.11 |

## 5. Anti-Leakage Protocol
- The columns `synthetic_record_id`, `record_type`, and `descriptive_tags` are strictly excluded from predictive models.
- For each target task (genre, mood, language), all direct label copies, sub-genres, secondary moods, and primary labels are strictly removed from input features.
- Evaluation metrics must always be reported as **synthetic-data experiments** and never as proven real-world audio comprehension.
