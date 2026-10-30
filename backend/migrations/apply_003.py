import sys
import os

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from app.core.config import settings
from sqlalchemy import create_engine, text

def apply_migration():
    engine = create_engine(settings.get_database_url())
    with engine.connect() as conn:
        has_col = conn.execute(text("SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'songs' AND COLUMN_NAME = 'artwork_path';")).scalar()
        if not has_col:
            conn.execute(text("ALTER TABLE songs ADD COLUMN artwork_path VARCHAR(768) NULL AFTER content_hash;"))
            print("Added artwork_path column.")
        else:
            print("artwork_path column already exists.")
        conn.execute(text("INSERT INTO schema_migrations (migration_name) VALUES ('003_artwork_and_classification') ON DUPLICATE KEY UPDATE migration_name = VALUES(migration_name);"))
        conn.commit()
        print("Migration 003 applied successfully.")
        
        cols = [r[0] for r in conn.execute(text("DESCRIBE songs;")).fetchall()]
        print("Updated songs columns:", cols)

if __name__ == "__main__":
    apply_migration()
