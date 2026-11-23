-- Koka — Cloudflare D1 Schema & Migrations (merged: koka + koka-full)
-- Apply with:
--   npx wrangler d1 execute kokaaq --remote --file db/d1-schema.sql
--
-- Contains: Users, encrypted Settings (with tunnel_url & stream_secret),
-- Library entries, Notes, Communities, User profiles, Rate limits,
-- Import logs, Watch progress, Manga/Novel read progress, Local media links,
-- and Metadata cache.

CREATE TABLE IF NOT EXISTS users (
  id            TEXT PRIMARY KEY,
  email         TEXT NOT NULL UNIQUE,
  name          TEXT NOT NULL,
  password_hash TEXT NOT NULL,       -- PBKDF2-SHA256, 100k iterations
  created_at    INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS settings (
  user_id       TEXT PRIMARY KEY,
  gemini_key    TEXT,                 -- AES-GCM ciphertext ("enc:" prefix)
  model         TEXT,
  anilist_user  TEXT,
  spoiler_free  INTEGER NOT NULL DEFAULT 1,
  theme         TEXT NOT NULL DEFAULT 'dark',
  light_theme   TEXT NOT NULL DEFAULT 'paper',
  dark_theme    TEXT NOT NULL DEFAULT 'umi',
  font          TEXT NOT NULL DEFAULT 'default',
  media_mode    TEXT NOT NULL DEFAULT 'ANIME',
  tunnel_url    TEXT,
  stream_secret TEXT,
  updated_at    INTEGER,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS library_entries (
  user_id       TEXT    NOT NULL,
  media_type    TEXT    NOT NULL,     -- ANIME | MANGA
  media_id      INTEGER NOT NULL,     -- AniList id
  status        TEXT    NOT NULL,     -- CURRENT | PLANNING | COMPLETED | PAUSED | DROPPED | REPEATING
  progress      INTEGER NOT NULL DEFAULT 0,
  score         REAL,                 -- decimals supported (8.5)
  favorite      INTEGER NOT NULL DEFAULT 0,
  started_at    TEXT,
  completed_at  TEXT,
  repeat_count  INTEGER,
  is_rewatching INTEGER NOT NULL DEFAULT 0,
  custom_links  TEXT    NOT NULL DEFAULT '[]',   -- JSON array of {label, url, isPrimary}
  tags          TEXT    NOT NULL DEFAULT '[]',   -- JSON array
  custom_lists  TEXT    NOT NULL DEFAULT '[]',   -- JSON array
  media         TEXT    NOT NULL,     -- JSON snapshot of the AniList media
  updated_at    INTEGER NOT NULL,
  added_at      INTEGER NOT NULL,
  PRIMARY KEY (user_id, media_type, media_id),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_library_status
  ON library_entries (user_id, media_type, status);
CREATE INDEX IF NOT EXISTS idx_library_updated
  ON library_entries (user_id, media_type, updated_at DESC);

CREATE TABLE IF NOT EXISTS notes (
  user_id    TEXT    NOT NULL,
  media_type TEXT    NOT NULL,
  media_id   INTEGER NOT NULL,
  title      TEXT    NOT NULL,
  body       TEXT    NOT NULL DEFAULT '',
  tags       TEXT    NOT NULL DEFAULT '[]',   -- JSON array
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (user_id, media_type, media_id),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_notes_updated
  ON notes (user_id, media_type, updated_at DESC);

CREATE TABLE IF NOT EXISTS communities (
  user_id      TEXT    NOT NULL,
  id           TEXT    NOT NULL,
  platform     TEXT    NOT NULL,     -- reddit | x | custom
  name         TEXT    NOT NULL,
  handle       TEXT    NOT NULL,
  url          TEXT    NOT NULL,
  category     TEXT    NOT NULL,
  description  TEXT,
  media_id     INTEGER,
  media_type   TEXT,
  media_title  TEXT,
  media_cover  TEXT,
  is_default   INTEGER NOT NULL DEFAULT 0,
  pinned       INTEGER NOT NULL DEFAULT 0,
  created_at   INTEGER NOT NULL,
  PRIMARY KEY (user_id, id),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS import_log (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    TEXT NOT NULL,
  source     TEXT NOT NULL,
  mode       TEXT NOT NULL,   -- merge | replace
  count      INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS user_profiles (
  user_id      TEXT PRIMARY KEY,
  profile_data TEXT NOT NULL,
  updated_at   INTEGER NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS rate_limits (
  key          TEXT PRIMARY KEY,
  attempts     INTEGER NOT NULL DEFAULT 0,
  locked_until INTEGER NOT NULL DEFAULT 0,
  updated_at   INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS watch_progress (
  slug             TEXT NOT NULL,
  season           TEXT NOT NULL,
  episode_file     TEXT NOT NULL,
  position_seconds REAL NOT NULL DEFAULT 0,
  duration_seconds REAL NOT NULL DEFAULT 0,
  completed        INTEGER NOT NULL DEFAULT 0,
  last_watched_at  TEXT NOT NULL,
  PRIMARY KEY (slug, season, episode_file)
);

CREATE INDEX IF NOT EXISTS idx_watch_progress_lastWatched
  ON watch_progress(last_watched_at DESC);

CREATE TABLE IF NOT EXISTS read_progress (
  slug         TEXT NOT NULL,
  chapter_file TEXT NOT NULL,
  page_number  INTEGER NOT NULL DEFAULT 1,
  total_pages  INTEGER NOT NULL DEFAULT 1,
  completed    INTEGER NOT NULL DEFAULT 0,
  last_read_at TEXT NOT NULL,
  PRIMARY KEY (slug, chapter_file)
);

CREATE INDEX IF NOT EXISTS idx_read_progress_lastRead
  ON read_progress(last_read_at DESC);

CREATE TABLE IF NOT EXISTS local_media_links (
  device_id    TEXT NOT NULL DEFAULT 'default',
  media_type   TEXT NOT NULL,
  media_id     INTEGER NOT NULL,
  folder_slug  TEXT NOT NULL,
  folder_name  TEXT NOT NULL,
  folder_path  TEXT NOT NULL,
  custom_title TEXT,
  linked_at    INTEGER NOT NULL,
  PRIMARY KEY (media_type, media_id)
);

CREATE INDEX IF NOT EXISTS idx_local_media_slug
  ON local_media_links(media_type, folder_slug);

CREATE TABLE IF NOT EXISTS metadata_cache (
  cache_key  TEXT PRIMARY KEY,
  payload    TEXT NOT NULL,
  fetched_at TEXT NOT NULL
);
