-- ============================================================================
-- Migration: 003_artwork_and_classification.sql
-- Description: Add persistent artwork path and support enhanced metadata classification
-- Target Database: music_player_db
-- ============================================================================

USE music_player_db;

-- 1. Extend Songs table with artwork_path
SET @dbname = DATABASE();
SET @tablename = 'songs';
SET @columnname = 'artwork_path';
SET @preparedStatement = (SELECT IF(
  (
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
    WHERE
      TABLE_SCHEMA = @dbname
      AND TABLE_NAME = @tablename
      AND COLUMN_NAME = @columnname
  ) > 0,
  'SELECT 1',
  'ALTER TABLE songs ADD COLUMN artwork_path VARCHAR(768) NULL AFTER content_hash'
));
PREPARE alterIfNotExists FROM @preparedStatement;
EXECUTE alterIfNotExists;
DEALLOCATE PREPARE alterIfNotExists;

-- 2. Record Migration
INSERT INTO schema_migrations (migration_name) 
VALUES ('003_artwork_and_classification') 
ON DUPLICATE KEY UPDATE migration_name = VALUES(migration_name);
