-- ============================================================================
-- Migration: 001_initial_schema.sql
-- Description: Initial normalized database schema for Music Player.
-- Target Database: music_player_db
-- Storage Engine: InnoDB
-- Character Set: utf8mb4
-- Collation: utf8mb4_unicode_ci
-- ============================================================================

USE music_player_db;

-- ----------------------------------------------------------------------------
-- 1. Migration History Tracker
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS schema_migrations (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    migration_name VARCHAR(255) NOT NULL UNIQUE,
    applied_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. Artists Table
-- Stores distinct artist entities to prevent redundant string duplication.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS artists (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    normalized_name VARCHAR(255) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_artists_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. Albums Table
-- Stores album entities associated optionally with an artist.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS albums (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    artist_id BIGINT UNSIGNED NULL,
    release_year SMALLINT UNSIGNED NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_albums_artist 
        FOREIGN KEY (artist_id) REFERENCES artists (id) 
        ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_albums_artist_id (artist_id),
    INDEX idx_albums_title (title)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. Songs Table
-- Core catalog representing local imported audio files.
-- Does not store raw binary audio data; tracks physical file availability.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS songs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    artist_id BIGINT UNSIGNED NULL,
    album_id BIGINT UNSIGNED NULL,
    file_path VARCHAR(1024) NOT NULL,
    normalized_path VARCHAR(768) NOT NULL UNIQUE,
    file_name VARCHAR(255) NOT NULL,
    file_format VARCHAR(16) NOT NULL,
    file_size_bytes BIGINT UNSIGNED NULL,
    duration_ms INT UNSIGNED NOT NULL DEFAULT 0,
    track_number INT UNSIGNED NULL,
    date_added TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_played_at TIMESTAMP NULL,
    is_available BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_songs_artist 
        FOREIGN KEY (artist_id) REFERENCES artists (id) 
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_songs_album 
        FOREIGN KEY (album_id) REFERENCES albums (id) 
        ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_songs_title (title),
    INDEX idx_songs_artist_id (artist_id),
    INDEX idx_songs_album_id (album_id),
    INDEX idx_songs_is_available (is_available),
    INDEX idx_songs_date_added (date_added),
    INDEX idx_songs_last_played_at (last_played_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. Playlists Table
-- User-created playlist containers.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS playlists (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_playlists_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 6. Playlist Songs Junction Table
-- Maps songs to playlists with ordering position.
-- Composite primary key (playlist_id, song_id) prevents accidental duplicate entries.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS playlist_songs (
    playlist_id BIGINT UNSIGNED NOT NULL,
    song_id BIGINT UNSIGNED NOT NULL,
    position INT UNSIGNED NOT NULL,
    added_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (playlist_id, song_id),
    CONSTRAINT fk_playlist_songs_playlist 
        FOREIGN KEY (playlist_id) REFERENCES playlists (id) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_playlist_songs_song 
        FOREIGN KEY (song_id) REFERENCES songs (id) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX idx_playlist_songs_position (playlist_id, position),
    INDEX idx_playlist_songs_song (song_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 7. Favorites Table
-- Records user favorites. Unique constraint on song_id prevents duplicate favorites.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS favorites (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    song_id BIGINT UNSIGNED NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_favorites_song 
        FOREIGN KEY (song_id) REFERENCES songs (id) 
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 8. Play History Table
-- Historical playback audit trail.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS play_history (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    song_id BIGINT UNSIGNED NOT NULL,
    played_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    playback_position_ms INT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT fk_play_history_song 
        FOREIGN KEY (song_id) REFERENCES songs (id) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX idx_play_history_played_at (played_at DESC),
    INDEX idx_play_history_song_id (song_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 9. Genres Table (Normalized)
-- Distinct genre tags.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS genres (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 10. Moods Table (Normalized)
-- Distinct mood tags.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS moods (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 11. Song Genres Junction Table
-- Supports many-to-many relationship between songs and genres.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS song_genres (
    song_id BIGINT UNSIGNED NOT NULL,
    genre_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (song_id, genre_id),
    CONSTRAINT fk_song_genres_song 
        FOREIGN KEY (song_id) REFERENCES songs (id) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_song_genres_genre 
        FOREIGN KEY (genre_id) REFERENCES genres (id) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX idx_song_genres_genre (genre_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 12. Song Moods Junction Table
-- Supports many-to-many relationship between songs and moods.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS song_moods (
    song_id BIGINT UNSIGNED NOT NULL,
    mood_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (song_id, mood_id),
    CONSTRAINT fk_song_moods_song 
        FOREIGN KEY (song_id) REFERENCES songs (id) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_song_moods_mood 
        FOREIGN KEY (mood_id) REFERENCES moods (id) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX idx_song_moods_mood (mood_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 13. Song Metadata Table
-- 1-to-1 extended metadata container for language, source, and future AI scoring.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS song_metadata (
    song_id BIGINT UNSIGNED PRIMARY KEY,
    language VARCHAR(64) NULL,
    metadata_source VARCHAR(64) NOT NULL DEFAULT 'ID3',
    confidence_score DECIMAL(5, 4) NULL,
    analyzed_at TIMESTAMP NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_song_metadata_song 
        FOREIGN KEY (song_id) REFERENCES songs (id) 
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- Record Migration
-- ----------------------------------------------------------------------------
INSERT INTO schema_migrations (migration_name) 
VALUES ('001_initial_schema') 
ON DUPLICATE KEY UPDATE migration_name = VALUES(migration_name);
