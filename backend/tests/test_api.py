import os
import sys
import unittest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from fastapi.testclient import TestClient

# Ensure backend package is in path
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from app.main import app
from app.models.base import Base
from app.api.deps import get_db

# Use isolated SQLite in-memory database for fast, self-contained unit and API tests
SQLALCHEMY_TEST_URL = "sqlite:///:memory:"

test_engine = create_engine(
    SQLALCHEMY_TEST_URL,
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=test_engine)


def override_get_db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()


class TestMusicPlayerAPI(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._prev_override = app.dependency_overrides.get(get_db)
        app.dependency_overrides[get_db] = override_get_db
        Base.metadata.create_all(bind=test_engine)
        cls.client = TestClient(app)

    @classmethod
    def tearDownClass(cls):
        Base.metadata.drop_all(bind=test_engine)
        if cls._prev_override:
            app.dependency_overrides[get_db] = cls._prev_override
        else:
            app.dependency_overrides.pop(get_db, None)

    def test_01_health_endpoint(self):
        """Verify liveness health check."""
        response = self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertEqual(data["status"], "ok")
        self.assertIn("Cross-Platform Music Player API", data["app"])

    def test_02_create_and_get_song(self):
        """Verify creating a song and retrieving it."""
        payload = {
            "title": "Starlight Echoes",
            "file_path": "C:/Music/Electronic/Starlight.mp3",
            "file_name": "Starlight.mp3",
            "file_format": "MP3",
            "file_size_bytes": 5242880,
            "duration_ms": 215000,
            "track_number": 3,
            "artist_name": "Antigravity Sound",
            "album_title": "Nebula Dreams",
            "genres": ["Synthwave", "Ambient"],
            "moods": ["Focus", "Relaxed"],
            "language": "en",
        }
        res = self.client.post("/api/v1/songs", json=payload)
        self.assertEqual(res.status_code, 201)
        data = res.json()
        self.assertEqual(data["title"], "Starlight Echoes")
        self.assertEqual(data["artist_name"], "Antigravity Sound")
        self.assertEqual(data["album_title"], "Nebula Dreams")
        self.assertIn("Synthwave", data["genres"])
        self.assertIn("Focus", data["moods"])
        self.assertIsNone(self.test_song_id if hasattr(self, "test_song_id") else None)
        TestMusicPlayerAPI.test_song_id = data["id"]

        # Retrieve song by ID
        get_res = self.client.get(f"/api/v1/songs/{data['id']}")
        self.assertEqual(get_res.status_code, 200)
        self.assertEqual(get_res.json()["title"], "Starlight Echoes")

    def test_03_duplicate_song_detection(self):
        """Verify duplicate import detection via normalized_path returns 409 Conflict."""
        # Same file path with different casing and backslashes
        duplicate_payload = {
            "title": "Duplicate Starlight",
            "file_path": r"c:\music\electronic\STARLIGHT.mp3",
            "artist_name": "Another Artist",
        }
        res = self.client.post("/api/v1/songs", json=duplicate_payload)
        self.assertEqual(res.status_code, 409)
        self.assertIn("already been imported", res.json()["detail"])

    def test_04_list_songs_and_search(self):
        """Verify song searching and pagination."""
        # Query search matching title
        res = self.client.get("/api/v1/songs?q=Starlight")
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertGreaterEqual(data["total"], 1)
        self.assertEqual(data["items"][0]["title"], "Starlight Echoes")

        # Query search not matching
        res_empty = self.client.get("/api/v1/songs?q=NonExistentSong12345")
        self.assertEqual(res_empty.status_code, 200)
        self.assertEqual(res_empty.json()["total"], 0)

    def test_05_update_song(self):
        """Verify updating song metadata and availability."""
        update_payload = {
            "title": "Starlight Echoes (Remastered)",
            "track_number": 4,
            "is_available": False,
        }
        res = self.client.patch(f"/api/v1/songs/{self.test_song_id}", json=update_payload)
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["title"], "Starlight Echoes (Remastered)")
        self.assertEqual(data["track_number"], 4)
        self.assertFalse(data["is_available"])

    def test_06_playlist_lifecycle(self):
        """Verify creating playlist, adding song, preventing duplicate song membership."""
        # Create playlist
        p_res = self.client.post(
            "/api/v1/playlists",
            json={"name": "Night Vibes", "description": "Chill nighttime songs"},
        )
        self.assertEqual(p_res.status_code, 201)
        playlist_id = p_res.json()["id"]

        # Add song
        add_res = self.client.post(
            f"/api/v1/playlists/{playlist_id}/songs",
            json={"song_id": self.test_song_id, "position": 1},
        )
        self.assertEqual(add_res.status_code, 201)
        self.assertEqual(add_res.json()["position"], 1)

        # Add same song again -> 409 Conflict
        dup_res = self.client.post(
            f"/api/v1/playlists/{playlist_id}/songs",
            json={"song_id": self.test_song_id},
        )
        self.assertEqual(dup_res.status_code, 409)

        # Retrieve playlist with songs
        get_p = self.client.get(f"/api/v1/playlists/{playlist_id}")
        self.assertEqual(get_p.status_code, 200)
        self.assertEqual(len(get_p.json()["songs"]), 1)

        # Remove song
        del_song_res = self.client.delete(f"/api/v1/playlists/{playlist_id}/songs/{self.test_song_id}")
        self.assertEqual(del_song_res.status_code, 204)

        # Clean up playlist
        del_p_res = self.client.delete(f"/api/v1/playlists/{playlist_id}")
        self.assertEqual(del_p_res.status_code, 204)

    def test_07_favorites_idempotency(self):
        """Verify adding favorite is idempotent and can be listed and removed."""
        # Add favorite
        fav1 = self.client.put(f"/api/v1/favorites/{self.test_song_id}")
        self.assertEqual(fav1.status_code, 200)
        fav1_id = fav1.json()["id"]

        # Add same favorite again -> must succeed and return same favorite
        fav2 = self.client.put(f"/api/v1/favorites/{self.test_song_id}")
        self.assertEqual(fav2.status_code, 200)
        self.assertEqual(fav2.json()["id"], fav1_id)

        # List favorites
        list_favs = self.client.get("/api/v1/favorites")
        self.assertEqual(list_favs.status_code, 200)
        self.assertGreaterEqual(list_favs.json()["total"], 1)

        # Delete favorite
        del_fav = self.client.delete(f"/api/v1/favorites/{self.test_song_id}")
        self.assertEqual(del_fav.status_code, 204)

    def test_08_listening_history_and_validation(self):
        """Verify recording playback event and payload validation."""
        # Valid playback event
        hist_res = self.client.post(
            "/api/v1/history",
            json={"song_id": self.test_song_id, "playback_position_ms": 125000},
        )
        self.assertEqual(hist_res.status_code, 201)
        self.assertEqual(hist_res.json()["playback_position_ms"], 125000)

        # Invalid song_id -> 404
        bad_song = self.client.post(
            "/api/v1/history",
            json={"song_id": 999999, "playback_position_ms": 1000},
        )
        self.assertEqual(bad_song.status_code, 404)

        # Negative position -> 422 Unprocessable Entity
        bad_pos = self.client.post(
            "/api/v1/history",
            json={"song_id": self.test_song_id, "playback_position_ms": -500},
        )
        self.assertEqual(bad_pos.status_code, 422)

    def test_09_metadata_routes(self):
        """Verify genre, mood, and song metadata retrieval."""
        genres_res = self.client.get("/api/v1/metadata/genres")
        self.assertEqual(genres_res.status_code, 200)
        self.assertTrue(any(g["name"] == "Synthwave" for g in genres_res.json()))

        moods_res = self.client.get("/api/v1/metadata/moods")
        self.assertEqual(moods_res.status_code, 200)
        self.assertTrue(any(m["name"] == "Focus" for m in moods_res.json()))

        meta_res = self.client.get(f"/api/v1/songs/{self.test_song_id}/metadata")
        self.assertEqual(meta_res.status_code, 200)
        self.assertEqual(meta_res.json()["language"], "en")

    def test_10_safe_song_deletion(self):
        """Verify safe deletion prevents deleting songs referenced by favorites or playlists without force."""
        # Re-add to favorites
        self.client.put(f"/api/v1/favorites/{self.test_song_id}")

        # Try to delete without force -> 409 Conflict
        del_try = self.client.delete(f"/api/v1/songs/{self.test_song_id}")
        self.assertEqual(del_try.status_code, 409)
        self.assertIn("referenced in", del_try.json()["detail"])

        # Force delete -> 204 No Content
        del_force = self.client.delete(f"/api/v1/songs/{self.test_song_id}?force=true")
        self.assertEqual(del_force.status_code, 204)

        # Verify song is now 404
        get_del = self.client.get(f"/api/v1/songs/{self.test_song_id}")
        self.assertEqual(get_del.status_code, 404)


if __name__ == "__main__":
    unittest.main()
