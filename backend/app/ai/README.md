# AI Music Analysis Pipeline

A modular machine learning and digital signal processing (DSP) subsystem for the Cross-Platform Music Player.

---

## 1. Overview & Architecture

The AI subsystem is structured as follows:

```
backend/app/ai/
├── config.py              # Central paths, feature mappings, and anti-leakage rules
├── dataset_validator.py   # Dataset loading, statistical auditing, and schema validation
├── preprocessing.py       # scikit-learn Pipeline (scaling, imputation, one-hot encoding, stratification)
├── train_models.py        # Reproducible model training (genre, mood, language) with baseline comparisons
├── evaluation.py          # Metric calculation (Accuracy, F1, per-class, confusion matrices) and reports
├── feature_extractor.py   # Genuine acoustic DSP extraction using Librosa from real audio files
├── inference.py           # Pipeline loading, feature validation, and ranked predictions
├── schemas.py             # Pydantic request and response schemas
├── service.py             # Orchestrator between API, DSP, inference, and MySQL persistence
└── artifacts/
    ├── models/            # Serialized joblib pipelines and metadata JSONs
    └── reports/           # Detailed evaluation JSON reports and markdown summaries
```

---

## 2. Dataset Validation & Integrity

The synthetic dataset `music_ai_synthetic_dataset_20000.csv` is validated on startup or on demand via `POST /api/ai/validate-dataset`.

### Validation Results Summary:
- **Total Records:** 20,000
- **Total Columns:** 34
- **Missing Values:** 0
- **Duplicate Rows:** 0
- **Unique Synthetic IDs:** 20,000 (0 duplicates)
- **Provenance Flag:** 100% of rows contain `record_type = "SYNTHETIC_NOT_REAL_AUDIO"`
- **Minimum Class Sizes:**
  - Genre: 100 examples (`target_genre`, 22 classes)
  - Mood: 467 examples (`target_mood`, 15 classes)
  - Language: 171 examples (`target_language`, 22 classes)

---

## 3. Models & Target Leakage Prevention

To ensure scientific integrity, strict anti-leakage barriers are enforced during data preparation:
- Direct copies of labels (`primary_genre`, `primary_mood`, `language`), subgenres, secondary moods, and metadata tag keywords (`descriptive_tags`, `region_or_tradition`) are **strictly excluded** from input features.
- Provenance and ID fields (`synthetic_record_id`, `record_type`) are **never used as features**.

### Input Features Used:
- **Numeric (10):** `tempo_bpm`, `energy`, `danceability`, `valence`, `acousticness`, `instrumentalness`, `speechiness`, `liveness`, `loudness_dbfs_estimate`, `duration_seconds`
- **Categorical (9):** `vocal_type`, `production_style`, `musical_key`, `musical_mode`, `time_signature`, `listening_context`, `release_decade`, `explicit_content`, `has_lyrics`

### Target Tasks:
1. **Genre Classification** (`target_genre`, 22 classes)
2. **Mood Classification** (`target_mood`, 15 classes)
3. **Language Classification** (`target_language`, 22 classes)

---

## 4. Experimental Evaluation Metrics

> **MANDATORY SCIENTIFIC NOTICE:**
> These results measure performance on synthetic data generated using artificial feature-label relationships. They do not establish predictive accuracy on real music.

| Task | Model | Test Accuracy | Macro F1 | Weighted F1 | Baseline (Most Frequent) Acc | Improvement |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Mood** | RandomForest (100 trees) | **42.37%** | 0.2993 | 0.3559 | 12.03% | **+30.34%** |
| **Language** | RandomForest (100 trees) | **14.60%** | 0.0196 | 0.0600 | 15.80% | -1.20% (Acoustics alone cannot predict language) |
| **Genre** | RandomForest (100 trees) | **11.27%** | 0.0196 | 0.0416 | 11.97% | -0.70% (22 fine-grained classes without audio DSP) |

### Key Insight on Language & Genre:
Acoustic metadata alone cannot reliably determine language without lyrics or vocal speech models. The empirical experiment clearly confirms that language cannot be inferred from tempo, valence, and energy alone.

---

## 5. Real-Audio DSP Feature Extraction

[AudioFeatureExtractor](file:///c:/Users/arjun/.gemini/antigravity-ide/scratch/music-player/backend/app/ai/feature_extractor.py) extracts genuine physical waveform features from real audio files using Librosa:
- **Duration & Sample Rate:** Real audio sample count / rate
- **Tempo:** Librosa beat-tracker tempo estimate
- **RMS Energy:** Mean, max, std
- **Zero-Crossing Rate:** Waveform frequency shift density
- **Spectral Features:** Centroid (Hz), Bandwidth (Hz), Rolloff (Hz)
- **13 MFCCs:** Timbral representation (means and standard deviations)
- **12 Chroma STFT:** Pitch class distributions

### Safety & Resource Limits:
- Max file upload: **25 MB**
- Max decoding duration: **300 seconds (5 minutes)** to prevent RAM exhaustion
- Secure temporary file generation with guaranteed cleanup in `finally` blocks
- Format validation: `.mp3`, `.wav`, `.ogg`, `.flac`, `.m4a`

---

## 6. How to Run Training & Testing

### A. Run Model Training
In PowerShell:
```powershell
cd C:\Users\arjun\.gemini\antigravity-ide\scratch\music-player\backend
python -m app.ai.train_models
```

### B. Run Automated Tests
```powershell
cd C:\Users\arjun\.gemini\antigravity-ide\scratch\music-player\backend
python -m unittest tests/test_ai_pipeline.py
```

### C. Start FastAPI Backend
```powershell
cd C:\Users\arjun\.gemini\antigravity-ide\scratch\music-player\backend
python -m uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```
Interactive Swagger docs: [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs)

---

## 7. API Endpoints

- `GET /api/ai/health`: Subsystem health, model readiness, and DSP status.
- `GET /api/ai/capabilities`: Supported formats, feature limits, and disclaimer.
- `POST /api/ai/validate-dataset`: Audits configured synthetic CSV dataset.
- `POST /api/ai/experimental/predict`: Runs multi-task inference for genre, mood, and language.
- `POST /api/ai/analyze-upload`: Accepts uploaded audio file (multipart/form-data) and returns DSP features.
- `GET /api/ai/reports/{task_name}`: Returns JSON evaluation report (`genre`, `mood`, `language`).

---

## 8. Transitioning to Real-World Training

When real, licensed audio datasets (e.g. Free Music Archive, GTZAN, or custom recorded tracks) become available:
1. Extract MFCCs, spectral centroid, zero-crossing rates, and chroma features using `AudioFeatureExtractor`.
2. Save extracted features alongside genuine human-annotated labels into a training table or Parquet file.
3. Update `TASKS_CONFIG` to point to the DSP feature columns.
4. Re-run `python -m app.ai.train_models` to fit new models on genuine audio distributions.
