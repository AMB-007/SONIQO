-- ============================================================================
-- Migration: 002_smart_playlists_and_library.sql
-- Description: Smart Playlists, Content Hashing, and Library Organization
-- Target Database: music_player_db
-- ============================================================================

USE music_player_db;

-- 1. Extend Playlists table for Smart Playlists
SET @dbname = DATABASE();
SET @tablename = "playlists";
SET @columnname = "playlist_type";
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  "SELECT 1",
  "ALTER TABLE playlists ADD COLUMN playlist_type VARCHAR(16) NOT NULL DEFAULT 'MANUAL' AFTER description;"
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

SET @columnname = "rules_json";
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  "SELECT 1",
  "ALTER TABLE playlists ADD COLUMN rules_json TEXT NULL AFTER playlist_type;"
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

-- 2. Extend Songs table for content hashing, play count, and source type
SET @tablename = "songs";
SET @columnname = "content_hash";
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  "SELECT 1",
  "ALTER TABLE songs ADD COLUMN content_hash VARCHAR(64) NULL AFTER normalized_path;"
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

SET @columnname = "play_count";
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  "SELECT 1",
  "ALTER TABLE songs ADD COLUMN play_count INT UNSIGNED NOT NULL DEFAULT 0 AFTER duration_ms;"
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

SET @columnname = "source_type";
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  "SELECT 1",
  "ALTER TABLE songs ADD COLUMN source_type VARCHAR(32) NOT NULL DEFAULT 'LOCAL_FILE' AFTER is_available;"
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

-- 3. Extend SongMetadata table for language verification and secondary languages
SET @tablename = "song_metadata";
SET @columnname = "language_verified";
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  "SELECT 1",
  "ALTER TABLE song_metadata ADD COLUMN language_verified BOOLEAN NOT NULL DEFAULT FALSE AFTER language;"
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

SET @columnname = "secondary_languages";
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  "SELECT 1",
  "ALTER TABLE song_metadata ADD COLUMN secondary_languages VARCHAR(255) NULL AFTER language_verified;"
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

-- 4. Create Imported Locations Table
CREATE TABLE IF NOT EXISTS imported_locations (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    folder_path VARCHAR(768) NOT NULL UNIQUE,
    is_recursive BOOLEAN NOT NULL DEFAULT TRUE,
    song_count INT UNSIGNED NOT NULL DEFAULT 0,
    last_scanned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Record Migration
INSERT INTO schema_migrations (migration_name) 
VALUES ('002_smart_playlists_and_library') 
ON DUPLICATE KEY UPDATE migration_name = VALUES(migration_name);
