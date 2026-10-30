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


class TestLibraryAPI(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._prev_override = app.dependency_overrides.get(get_db)
        app.dependency_overrides[get_db] = override_get_db
        Base.metadata.create_all(bind=test_engine)
        cls.client = TestClient(app)

        # Seed songs with languages and moods
        cls.song_malayalam_romantic = cls.client.post(
            "/api/v1/songs",
            json={
                "title": "Aaradhike",
                "file_path": "C:/Music/Malayalam/Aaradhike.mp3",
                "artist_name": "Sushin Shyam",
                "album_title": "Ambili",
                "genres": ["Soundtrack"],
                "moods": ["Romantic", "Calm"],
                "language": "Malayalam",
                "language_verified": True,
                "content_hash": "hash_aaradhike_123",
                "play_count": 42,
            },
        ).json()

        cls.song_tamil_energetic = cls.client.post(
            "/api/v1/songs",
            json={
                "title": "Vaathi Coming",
                "file_path": "C:/Music/Tamil/VaathiComing.mp3",
                "artist_name": "Anirudh Ravichander",
                "album_title": "Master",
                "genres": ["Kuthu", "Soundtrack"],
                "moods": ["Energetic"],
                "language": "Tamil",
                "language_verified": True,
                "content_hash": "hash_vaathi_456",
                "play_count": 88,
            },
        ).json()

        cls.song_hindi_calm = cls.client.post(
            "/api/v1/songs",
            json={
                "title": "Tum Hi Ho",
                "file_path": "C:/Music/Hindi/TumHiHo.mp3",
                "artist_name": "Arijit Singh",
                "album_title": "Aashiqui 2",
                "genres": ["Bollywood"],
                "moods": ["Romantic", "Sad"],
                "language": "Hindi",
                "language_verified": False,
                "content_hash": "hash_tumhiho_789",
                "play_count": 15,
            },
        ).json()

        cls.song_english_focus = cls.client.post(
            "/api/v1/songs",
            json={
                "title": "Weightless",
                "file_path": "C:/Music/English/Weightless.mp3",
                "artist_name": "Marconi Union",
                "album_title": "Ambient 1",
                "genres": ["Ambient"],
                "moods": ["Focus", "Calm"],
                "language": "English",
                "language_verified": True,
                "content_hash": "hash_weightless_101",
                "play_count": 5,
            },
        ).json()

        cls.song_unclassified = cls.client.post(
            "/api/v1/songs",
            json={
                "title": "Track Unknown",
                "file_path": "C:/Music/Unknown/Track01.mp3",
                "artist_name": "Unknown Artist",
                "album_title": "Unknown Album",
                "genres": [],
                "moods": [],
                "language": None,
                "language_verified": False,
            },
        ).json()

    @classmethod
    def tearDownClass(cls):
        Base.metadata.drop_all(bind=test_engine)
        if cls._prev_override:
            app.dependency_overrides[get_db] = cls._prev_override
        else:
            app.dependency_overrides.pop(get_db, None)

    def test_01_get_collections_summary(self):
        """Verify dynamic collections summary includes languages, moods, artists, albums."""
        response = self.client.get("/api/v1/library/collections")
        self.assertEqual(response.status_code, 200)
        data = response.json()

        self.assertIn("languages", data)
        self.assertIn("moods", data)
        self.assertIn("genres", data)
        self.assertIn("artists", data)
        self.assertIn("albums", data)
        self.assertIn("total_songs", data)
        self.assertEqual(data["total_songs"], 5)

        languages = {item["name"]: item["count"] for item in data["languages"]}
        self.assertEqual(languages.get("Malayalam"), 1)
        self.assertEqual(languages.get("Tamil"), 1)
        self.assertEqual(languages.get("Hindi"), 1)
        self.assertEqual(languages.get("English"), 1)
        self.assertEqual(languages.get("Unknown / Other"), 1)

        moods = {item["name"]: item["count"] for item in data["moods"]}
        self.assertEqual(moods.get("Romantic"), 2)
        self.assertEqual(moods.get("Calm"), 2)
        self.assertEqual(moods.get("Energetic"), 1)
        self.assertEqual(moods.get("Unclassified"), 1)

    def test_02_filter_songs_by_language(self):
        """Verify filtering songs by language via GET /api/v1/songs."""
        response = self.client.get("/api/v1/songs?language=Malayalam")
        self.assertEqual(response.status_code, 200)
        data = response.json()
        items = data["items"]
        self.assertEqual(len(items), 1)
        self.assertEqual(items[0]["title"], "Aaradhike")

    def test_03_sort_songs_by_play_count(self):
        """Verify sorting songs by play count descending."""
        response = self.client.get("/api/v1/songs?sort_by=play_count")
        self.assertEqual(response.status_code, 200)
        data = response.json()
        items = data["items"]
        self.assertGreaterEqual(len(items), 4)
        # First should be Vaathi Coming (88), then Aaradhike (42)
        self.assertEqual(items[0]["title"], "Vaathi Coming")
        self.assertEqual(items[1]["title"], "Aaradhike")

    def test_04_evaluate_smart_playlist_and_rule(self):
        """Verify smart playlist evaluation with AND conditions."""
        payload = {
            "operator": "AND",
            "rules": [
                {"field": "language", "operator": "equals", "value": "Malayalam"},
                {"field": "mood", "operator": "contains", "value": "Romantic"},
            ],
        }
        response = self.client.post("/api/v1/library/smart-playlists/evaluate", json=payload)
        self.assertEqual(response.status_code, 200)
        data = response.json()
        items = data["items"]
        self.assertEqual(len(items), 1)
        self.assertEqual(items[0]["title"], "Aaradhike")

    def test_05_evaluate_smart_playlist_or_rule(self):
        """Verify smart playlist evaluation with OR conditions."""
        payload = {
            "operator": "OR",
            "rules": [
                {"field": "language", "operator": "equals", "value": "Malayalam"},
                {"field": "language", "operator": "equals", "value": "Tamil"},
            ],
        }
        response = self.client.post("/api/v1/library/smart-playlists/evaluate", json=payload)
        self.assertEqual(response.status_code, 200)
        data = response.json()
        items = data["items"]
        titles = {s["title"] for s in items}
        self.assertIn("Aaradhike", titles)
        self.assertIn("Vaathi Coming", titles)
        self.assertNotIn("Tum Hi Ho", titles)

    def test_06_register_and_list_imported_locations(self):
        """Verify registering and listing imported folder locations."""
        post_res = self.client.post(
            "/api/v1/library/locations",
            json={
                "folder_path": "C:/Users/Test/Music",
                "is_recursive": True,
                "song_count": 42,
            },
        )
        self.assertEqual(post_res.status_code, 201)
        loc = post_res.json()
        self.assertEqual(loc["folder_path"], "C:/Users/Test/Music")
        self.assertTrue(loc["is_recursive"])

        get_res = self.client.get("/api/v1/library/locations")
        self.assertEqual(get_res.status_code, 200)
        locs = get_res.json()
        self.assertEqual(len(locs), 1)
        self.assertEqual(locs[0]["folder_path"], "C:/Users/Test/Music")

    def test_07_update_song_language_and_moods(self):
        """Verify updating song metadata (language, verification, moods) reflects in collections."""
        song_id = self.song_unclassified["id"]
        update_res = self.client.patch(
            f"/api/v1/songs/{song_id}",
            json={
                "language": "Malayalam",
                "language_verified": True,
                "moods": ["Devotional"],
            },
        )
        self.assertEqual(update_res.status_code, 200)
        updated = update_res.json()
        self.assertEqual(updated["language"], "Malayalam")
        self.assertTrue(updated["language_verified"])
        self.assertIn("Devotional", updated["moods"])

        # Check collections summary now shows 2 Malayalam songs
        summary_res = self.client.get("/api/v1/library/collections")
        self.assertEqual(summary_res.status_code, 200)
        data = summary_res.json()
        languages = {item["name"]: item["count"] for item in data["languages"]}
        self.assertEqual(languages.get("Malayalam"), 2)

    def test_08_bulk_create_songs_with_deduplication(self):
        """Verify bulk creation of songs with shared artists/albums and deduplication."""
        songs_batch = [
            {
                "title": f"Bulk Track {i}",
                "file_path": f"C:/Music/Bulk/track_{i}.mp3",
                "artist_name": "Bulk Artist A" if i < 5 else "Bulk Artist B",
                "album_title": "Bulk Album 1",
                "genres": ["Rock", "Pop"],
                "moods": ["Energetic"],
                "language": "English",
                "duration_ms": 200000 + i * 1000,
            }
            for i in range(10)
        ]

        # 1. First bulk import: 10 created, 0 skipped
        res = self.client.post("/api/v1/library/songs/bulk", json={"songs": songs_batch})
        self.assertEqual(res.status_code, 201)
        data = res.json()
        self.assertEqual(data["created_count"], 10)
        self.assertEqual(data["skipped_count"], 0)
        self.assertEqual(len(data["songs"]), 10)
        self.assertEqual(data["songs"][0]["artist_name"], "Bulk Artist A")
        self.assertEqual(data["songs"][0]["album_title"], "Bulk Album 1")

        # 2. Second bulk import with 10 duplicates + 5 new songs
        new_batch = list(songs_batch) + [
            {
                "title": f"New Bulk Track {j}",
                "file_path": f"C:/Music/Bulk/new_track_{j}.mp3",
                "artist_name": "Bulk Artist A",
                "album_title": "Bulk Album 1",
                "language": "Hindi",
                "duration_ms": 180000,
            }
            for j in range(5)
        ]
        res2 = self.client.post("/api/v1/library/songs/bulk", json={"songs": new_batch})
        self.assertEqual(res2.status_code, 201)
        data2 = res2.json()
        self.assertEqual(data2["created_count"], 5)
        self.assertEqual(data2["skipped_count"], 10)
        self.assertEqual(len(data2["songs"]), 5)

        # 3. Empty list handled gracefully
        res3 = self.client.post("/api/v1/library/songs/bulk", json={"songs": []})
        self.assertEqual(res3.status_code, 201)
        data3 = res3.json()
        self.assertEqual(data3["created_count"], 0)
        self.assertEqual(data3["skipped_count"], 0)


if __name__ == "__main__":
    unittest.main()
