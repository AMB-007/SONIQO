# Cross-Platform Music Player - FastAPI Backend

A secure, normalized Python FastAPI backend connecting to MySQL Server 8.0 (`music_player_db`) for the Windows and Android Flutter music player.

---

## 1. Directory Structure

```
backend/
├── app/
│   ├── __init__.py
│   ├── main.py                     # Application entry point, lifespan, CORS, and error handlers
│   ├── core/
│   │   ├── __init__.py
│   │   └── config.py               # Environment configuration with safe URL masking
│   ├── db/
│   │   ├── __init__.py
│   │   └── connection.py           # SQLAlchemy 2.0 engine, pooling, get_db session dependency
│   ├── models/
│   │   ├── __init__.py
│   │   ├── base.py                 # DeclarativeBase with cross-engine BigIntId support
│   │   └── models.py               # 13 SQLAlchemy ORM models mapped to MySQL InnoDB tables
│   ├── schemas/
│   │   ├── __init__.py
│   │   ├── common.py               # Generic PaginatedResponse, health models
│   │   ├── song.py                 # SongCreate, SongUpdate, SongResponse
│   │   ├── playlist.py             # PlaylistCreate, PlaylistUpdate, PlaylistResponse
│   │   ├── favorite.py             # FavoriteResponse
│   │   ├── history.py              # PlayHistoryCreate, PlayHistoryResponse
│   │   └── metadata.py             # Genre, Mood, and extended metadata schemas
│   ├── services/
│   │   ├── __init__.py
│   │   ├── song_service.py         # Song business logic, duplicate path checking, safe deletion
│   │   ├── playlist_service.py     # Playlist track management and ordering
│   │   ├── favorite_service.py     # Idempotent favorite additions and removals
│   │   ├── history_service.py      # Playback event logging and auditing
│   │   └── metadata_service.py     # Genre, mood, and metadata management
│   └── api/
│       ├── __init__.py
│       ├── deps.py                 # get_db dependency injection
│       └── routes/
│           ├── __init__.py
│           ├── health.py           # GET /health and GET /health/db (SELECT 1 probe)
│           ├── songs.py            # /api/v1/songs CRUD, search, filter, pagination
│           ├── playlists.py        # /api/v1/playlists CRUD, track ordering
│           ├── favorites.py        # /api/v1/favorites listing, idempotent PUT, DELETE
│           ├── history.py          # /api/v1/history logging and recent queries
│           └── metadata.py         # /api/v1/metadata/genres, moods, song metadata
├── migrations/
│   ├── 001_initial_schema.sql      # MySQL Workbench DDL migration
│   ├── verify_schema.sql           # Non-destructive schema inspection script
│   └── run_migrations.py           # Python migration execution and validation runner
├── tests/
│   ├── __init__.py
│   ├── test_api.py                 # Fast in-memory unit tests (all endpoints and validation)
│   └── test_mysql_integration.py   # Live MySQL Server 8.0 integration tests (with rollback)
├── .env.example                    # Environment template with placeholder values
├── .gitignore                      # Git ignore rules for .env and Python build artifacts
├── README.md                       # Backend documentation and launch guide
└── requirements.txt                # Python package dependencies
```

---

## 2. Environment Configuration

Create a `.env` file in the `backend/` directory or project root based on `.env.example`:

```ini
# Database Configuration
MYSQL_HOST=127.0.0.1
MYSQL_PORT=3306
MYSQL_DATABASE=music_player_db
MYSQL_USER=root
MYSQL_PASSWORD=your_password_here

# API Server Configuration
API_HOST=127.0.0.1
API_PORT=8000
API_DEBUG=false

# Allowed CORS Origins
CORS_ORIGINS=http://localhost:8000,http://127.0.0.1:8000,http://10.0.2.2:8000
```

> [!IMPORTANT]
> Never commit real database passwords or `.env` files to source control. `.env` is ignored by `.gitignore`.

---

## 3. How to Start the Backend Server

From the project root directory in PowerShell:

```powershell
# Set database password in environment or ensure it is in backend/.env
$env:MYSQL_PASSWORD = "your_mysql_password"

# Launch Uvicorn dev server
python -m uvicorn app.main:app --app-dir backend --host 127.0.0.1 --port 8000 --reload
```

---

## 4. Verification and Endpoints

Once running, access the following in your browser or with `curl`:

1. **Interactive OpenAPI Documentation:**  
   [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs)
2. **ReDoc Alternative Documentation:**  
   [http://127.0.0.1:8000/redoc](http://127.0.0.1:8000/redoc)
3. **Application Liveness Health Check:**  
   [http://127.0.0.1:8000/health](http://127.0.0.1:8000/health)  
   *Expected response:* `{"status": "ok", "app": "Cross-Platform Music Player API", "version": "1.0.0"}`
4. **Database Readiness Probe:**  
   [http://127.0.0.1:8000/health/db](http://127.0.0.1:8000/health/db)  
   *Expected response:* `{"status": "connected", "database": "music_player_db", "detail": "MySQL Server connection healthy and operational."}`

---

## 5. Network Guidance for Flutter Cross-Platform Targets

- **Windows Desktop:**  
  The Flutter Windows app communicates directly with `http://127.0.0.1:8000`.
- **Android Emulator:**  
  The standard Android Virtual Device runs in its own virtual network. To reach the host Windows machine, the emulator uses `http://10.0.2.2:8000` instead of `127.0.0.1:8000`.
- **Physical Android Device:**  
  1. The Android phone and host PC must be on the same local Wi-Fi / LAN network.  
  2. The backend server must be bound to `0.0.0.0` (or the host's LAN IP).  
  3. Windows Firewall must allow incoming TCP traffic on port 8000.  
  4. The Flutter client should target `http://<HOST_LAN_IP>:8000` (e.g. `http://192.168.1.50:8000`).

---

## 6. Running Automated Tests

Run the full automated test suite:

```powershell
$env:MYSQL_PASSWORD = "your_mysql_password"
python -m unittest discover backend/tests
```

- **`test_api.py`:** Fast unit and API contract tests using an in-memory database with test client fixtures.
- **`test_mysql_integration.py`:** Live tests against MySQL Server 8.0 verifying connectivity, constraints, foreign keys, cascades, and rollback isolation.
