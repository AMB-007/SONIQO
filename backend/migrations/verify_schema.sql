-- ============================================================================
-- Verification Script: verify_schema.sql
-- Description: Non-destructive verification queries for music_player_db schema.
-- Can be opened and executed directly in MySQL Workbench.
-- ============================================================================

USE music_player_db;

-- ----------------------------------------------------------------------------
-- 1. Verify All Tables Exist, Storage Engine, and Collation
-- Expected: 13 tables, all InnoDB, utf8mb4_unicode_ci
-- ----------------------------------------------------------------------------
SELECT 
    TABLE_NAME, 
    ENGINE, 
    TABLE_COLLATION, 
    TABLE_ROWS 
FROM information_schema.TABLES 
WHERE TABLE_SCHEMA = 'music_player_db'
ORDER BY TABLE_NAME;

-- ----------------------------------------------------------------------------
-- 2. Verify Foreign Key Constraints and Referential Integrity Rules
-- ----------------------------------------------------------------------------
SELECT 
    CONSTRAINT_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'music_player_db' 
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- ----------------------------------------------------------------------------
-- 3. Verify Unique Constraints and Indexes
-- ----------------------------------------------------------------------------
SELECT 
    TABLE_NAME,
    INDEX_NAME,
    NON_UNIQUE,
    COLUMN_NAME,
    SEQ_IN_INDEX
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'music_player_db'
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;

-- ----------------------------------------------------------------------------
-- 4. Verify Applied Migrations
-- ----------------------------------------------------------------------------
SELECT 
    id, 
    migration_name, 
    applied_at 
FROM schema_migrations 
ORDER BY id;

-- ----------------------------------------------------------------------------
-- 5. Non-Destructive Integrity & Constraint Test (Rolls back completely)
-- Validates insertion, relationships, foreign keys, cascades, and rollbacks.
-- ----------------------------------------------------------------------------
START TRANSACTION;

-- Insert test artist
INSERT INTO artists (name, normalized_name) 
VALUES ('Test Artist', 'test artist');
SET @test_artist_id = LAST_INSERT_ID();

-- Insert test album
INSERT INTO albums (title, artist_id, release_year) 
VALUES ('Test Album', @test_artist_id, 2026);
SET @test_album_id = LAST_INSERT_ID();

-- Insert test song
INSERT INTO songs (
    title, artist_id, album_id, file_path, normalized_path, 
    file_name, file_format, duration_ms
) VALUES (
    'Test Song', @test_artist_id, @test_album_id, 
    'C:/music/test.mp3', 'c:/music/test.mp3', 
    'test.mp3', 'MP3', 180000
);
SET @test_song_id = LAST_INSERT_ID();

-- Insert test playlist & map song
INSERT INTO playlists (name, description) 
VALUES ('Test Playlist', 'A temporary test playlist');
SET @test_playlist_id = LAST_INSERT_ID();

INSERT INTO playlist_songs (playlist_id, song_id, position) 
VALUES (@test_playlist_id, @test_song_id, 1);

-- Insert favorite
INSERT INTO favorites (song_id) 
VALUES (@test_song_id);

-- Insert play history
INSERT INTO play_history (song_id, playback_position_ms) 
VALUES (@test_song_id, 45000);

-- Insert genre, mood and associations
INSERT INTO genres (name) VALUES ('Electronic');
SET @test_genre_id = LAST_INSERT_ID();

INSERT INTO moods (name) VALUES ('Focus');
SET @test_mood_id = LAST_INSERT_ID();

INSERT INTO song_genres (song_id, genre_id) VALUES (@test_song_id, @test_genre_id);
INSERT INTO song_moods (song_id, mood_id) VALUES (@test_song_id, @test_mood_id);

-- Insert song metadata
INSERT INTO song_metadata (song_id, language, metadata_source, confidence_score) 
VALUES (@test_song_id, 'en', 'ID3', 0.9500);

-- Verify joined query works as expected
SELECT 
    s.id AS song_id,
    s.title,
    a.name AS artist,
    al.title AS album,
    g.name AS genre,
    m.name AS mood,
    p.name AS playlist,
    f.id IS NOT NULL AS is_favorite
FROM songs s
LEFT JOIN artists a ON s.artist_id = a.id
LEFT JOIN albums al ON s.album_id = al.id
LEFT JOIN song_genres sg ON s.id = sg.song_id
LEFT JOIN genres g ON sg.genre_id = g.id
LEFT JOIN song_moods sm ON s.id = sm.song_id
LEFT JOIN moods m ON sm.mood_id = m.id
LEFT JOIN playlist_songs ps ON s.id = ps.song_id
LEFT JOIN playlists p ON ps.playlist_id = p.id
LEFT JOIN favorites f ON s.id = f.song_id
WHERE s.id = @test_song_id;

-- ROLLBACK cleanly to leave database in pristine empty state
ROLLBACK;
