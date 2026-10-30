import os
import sys
import re
import pymysql

def execute_sql_file(cursor, file_path):
    with open(file_path, "r", encoding="utf-8") as f:
        content = f.read()

    # Split SQL file into statements, handling multi-line comments and semicolons
    statements = []
    current_stmt = []
    for line in content.splitlines():
        trimmed = line.strip()
        if trimmed.startswith("--") or not trimmed:
            continue
        current_stmt.append(line)
        if trimmed.endswith(";"):
            stmt_text = "\n".join(current_stmt).strip()
            if stmt_text.endswith(";"):
                stmt_text = stmt_text[:-1].strip()
            if stmt_text:
                statements.append(stmt_text)
            current_stmt = []

    for stmt in statements:
        # Ignore USE statement since database is selected on connection
        if stmt.upper().startswith("USE "):
            continue
        cursor.execute(stmt)

def run_migrations():
    password = os.environ.get("DB_PASSWORD")
    if not password and len(sys.argv) > 1:
        password = sys.argv[1]

    if not password:
        print("[ERROR] DB_PASSWORD environment variable is required.", file=sys.stderr)
        sys.exit(1)

    host = os.environ.get("DB_HOST", "127.0.0.1")
    port = int(os.environ.get("DB_PORT", 3306))
    user = os.environ.get("DB_USER", "root")
    database = os.environ.get("DB_NAME", "music_player_db")

    print(f"Connecting to MySQL ({host}:{port}) as '{user}' on database '{database}'...")
    try:
        connection = pymysql.connect(
            host=host,
            port=port,
            user=user,
            password=password,
            database=database,
            charset="utf8mb4",
            autocommit=False
        )
    except pymysql.MySQLError as e:
        print(f"[FAILED] Could not connect: {e}", file=sys.stderr)
        sys.exit(2)

    script_dir = os.path.dirname(os.path.abspath(__file__))
    migration_files = sorted([
        os.path.join(script_dir, f) for f in os.listdir(script_dir)
        if f.endswith(".sql") and f.startswith("0")
    ])

    try:
        with connection.cursor() as cursor:
            for migration_file in migration_files:
                print(f"Executing migration: {os.path.basename(migration_file)}...")
                execute_sql_file(cursor, migration_file)
                connection.commit()
                print(f"[SUCCESS] {os.path.basename(migration_file)} executed and committed.")

            # Run Verification Query
            cursor.execute("""
                SELECT TABLE_NAME, ENGINE, TABLE_COLLATION 
                FROM information_schema.TABLES 
                WHERE TABLE_SCHEMA = %s
                ORDER BY TABLE_NAME;
            """, (database,))
            tables = cursor.fetchall()

            print("\n--- Verified Schema Tables ---")
            for t in tables:
                print(f"  - Table: {t[0]:<20} | Engine: {t[1]:<8} | Collation: {t[2]}")
            print(f"Total tables created: {len(tables)}")

            # Check Migration Log
            cursor.execute("SELECT id, migration_name, applied_at FROM schema_migrations;")
            migrations = cursor.fetchall()
            print("\n--- Applied Migrations ---")
            for m in migrations:
                print(f"  - ID: {m[0]} | Name: {m[1]} | Applied: {m[2]}")

            # Run Transaction Rollback Test
            print("\n--- Running Non-Destructive Integrity Test ---")
            # 1. Insert Artist
            cursor.execute("INSERT INTO artists (name, normalized_name) VALUES ('Test Artist', 'test artist');")
            artist_id = cursor.lastrowid

            # 2. Insert Album
            cursor.execute("INSERT INTO albums (title, artist_id, release_year) VALUES ('Test Album', %s, 2026);", (artist_id,))
            album_id = cursor.lastrowid

            # 3. Insert Song
            cursor.execute("""
                INSERT INTO songs (
                    title, artist_id, album_id, file_path, normalized_path, 
                    file_name, file_format, duration_ms
                ) VALUES (
                    'Test Song', %s, %s, 'C:/music/test.mp3', 'c:/music/test.mp3', 
                    'test.mp3', 'MP3', 180000
                );
            """, (artist_id, album_id))
            song_id = cursor.lastrowid

            # 4. Insert Playlist & Map Song
            cursor.execute("INSERT INTO playlists (name, description) VALUES ('Test Playlist', 'Desc');")
            playlist_id = cursor.lastrowid

            cursor.execute("INSERT INTO playlist_songs (playlist_id, song_id, position) VALUES (%s, %s, 1);", (playlist_id, song_id))

            # 5. Insert Favorite
            cursor.execute("INSERT INTO favorites (song_id) VALUES (%s);", (song_id,))

            # 6. Insert Play History
            cursor.execute("INSERT INTO play_history (song_id, playback_position_ms) VALUES (%s, 45000);", (song_id,))

            # 7. Insert Genres, Moods, Metadata
            cursor.execute("INSERT INTO genres (name) VALUES ('Electronic');")
            genre_id = cursor.lastrowid
            cursor.execute("INSERT INTO moods (name) VALUES ('Focus');")
            mood_id = cursor.lastrowid

            cursor.execute("INSERT INTO song_genres (song_id, genre_id) VALUES (%s, %s);", (song_id, genre_id))
            cursor.execute("INSERT INTO song_moods (song_id, mood_id) VALUES (%s, %s);", (song_id, mood_id))
            cursor.execute("""
                INSERT INTO song_metadata (song_id, language, metadata_source, confidence_score) 
                VALUES (%s, 'en', 'ID3', 0.9500);
            """, (song_id,))

            # 8. Query Joined Record
            cursor.execute("""
                SELECT s.title, a.name, al.title, g.name, m.name, p.name, f.id IS NOT NULL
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
                WHERE s.id = %s;
            """, (song_id,))
            joined = cursor.fetchone()
            print(f"  - Joined integrity check: Song='{joined[0]}', Artist='{joined[1]}', Album='{joined[2]}', Genre='{joined[3]}', Mood='{joined[4]}', Playlist='{joined[5]}', Favorited={bool(joined[6])}")

            # Rollback test data
            connection.rollback()
            print("  - Transaction rolled back. Zero test rows retained.")

            # Double check row counts are 0
            cursor.execute("SELECT COUNT(*) FROM songs;")
            count = cursor.fetchone()[0]
            print(f"  - Final songs table row count: {count}")

    except Exception as ex:
        connection.rollback()
        print(f"[ERROR] Migration failed: {ex}", file=sys.stderr)
        sys.exit(3)
    finally:
        connection.close()

if __name__ == "__main__":
    run_migrations()
