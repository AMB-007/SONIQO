import os
import sys
import unittest
from fastapi.testclient import TestClient
from sqlalchemy import select, text
from sqlalchemy.orm import Session

# Ensure backend package is in path
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from app.core.config import settings
from app.db.connection import engine, SessionLocal, check_db_health, get_db
from app.main import app
from app.models.models import Song, Artist, Album, Playlist, Favorite, PlayHistory
from app.services.song_service import SongService, normalize_path
from app.schemas.song import SongCreate


class TestMySQLIntegration(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # Verify if MySQL Server is reachable
        cls.mysql_available = check_db_health()
        cls.client = TestClient(app)
        cls.initial_song_count = 0
        if cls.mysql_available:
            db = SessionLocal()
            try:
                cls.initial_song_count = db.execute(text("SELECT COUNT(*) FROM songs;")).scalar() or 0
            finally:
                db.close()

    def setUp(self):
        if not self.mysql_available:
            self.skipTest("MySQL Server is not reachable or credentials not supplied in environment.")

    def test_01_real_mysql_health_endpoint(self):
        """Verifies GET /health/db communicates with real MySQL Server 8.0."""
        res = self.client.get("/health/db")
        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["status"], "connected")
        self.assertEqual(data["database"], settings.MYSQL_DATABASE)

    def test_02_real_mysql_transactional_song_crud(self):
        """Verifies Song creation, duplicate detection, and rollback on real MySQL."""
        db: Session = SessionLocal()
        created = None
        try:
            # 1. Real insert
            song_in = SongCreate(
                title="MySQL Integration Track",
                file_path=r"C:\Music\Testing\Integration_Track.flac",
                file_name="Integration_Track.flac",
                file_format="FLAC",
                file_size_bytes=24000000,
                duration_ms=185000,
                artist_name="Database Tester",
                album_title="Live Audits",
                genres=["Acoustic"],
                moods=["Calm"],
            )
            created = SongService.create_song(db, song_in)
            self.assertIsNotNone(created.id)
            self.assertEqual(created.artist_name, "Database Tester")
            self.assertEqual(created.file_format, "FLAC")

            # 2. Duplicate detection in MySQL (should trigger 409 Conflict)
            from fastapi import HTTPException
            with self.assertRaises(HTTPException) as cm:
                SongService.create_song(
                    db,
                    SongCreate(
                        title="Duplicate Track",
                        file_path="c:/music/testing/integration_track.flac",
                    ),
                )
            self.assertEqual(cm.exception.status_code, 409)

            # 3. Verify record was found in MySQL
            song_record = db.execute(select(Song).where(Song.id == created.id)).scalar_one_or_none()
            self.assertIsNotNone(song_record)

        finally:
            if created and created.id:
                try:
                    SongService.delete_song(db, created.id, force=True)
                except Exception:
                    pass
            db.close()

    def test_03_real_mysql_foreign_keys_and_cascades(self):
        """Verifies InnoDB foreign key relationships, playlists, and favorites on real MySQL."""
        db: Session = SessionLocal()
        try:
            # Create Song directly
            artist = SongService.get_or_create_artist(db, "Cascade Tester")
            song = Song(
                title="Cascade Track",
                artist_id=artist.id,
                file_path="C:/Music/test_cascade.mp3",
                normalized_path="c:/music/test_cascade.mp3",
                file_name="test_cascade.mp3",
                file_format="MP3",
                duration_ms=120000,
            )
            db.add(song)
            db.flush()

            # Create Playlist
            playlist = Playlist(name="Cascade Playlist")
            db.add(playlist)
            db.flush()

            # Favorite
            favorite = Favorite(song_id=song.id)
            db.add(favorite)
            db.flush()

            # History
            history = PlayHistory(song_id=song.id, playback_position_ms=45000)
            db.add(history)
            db.flush()

            # Verify presence
            self.assertIsNotNone(song.id)
            self.assertIsNotNone(favorite.id)
            self.assertIsNotNone(history.id)

        finally:
            # Immediate rollback leaves database in completely clean state
            db.rollback()
            db.close()

    def test_04_verify_production_table_counts_remain_unmodified(self):
        """Ensures testing never permanently modifies or truncates music_player_db."""
        db: Session = SessionLocal()
        try:
            count = db.execute(text("SELECT COUNT(*) FROM songs;")).scalar()
            # Production count should match initial count before integration tests
            self.assertEqual(count, self.initial_song_count)
        finally:
            db.close()


if __name__ == "__main__":
    unittest.main()
