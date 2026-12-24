CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  email TEXT UNIQUE,
  password_hash TEXT,
  username TEXT UNIQUE NOT NULL,
  display_name TEXT NOT NULL,
  avatar_url TEXT,
  role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
  github_id TEXT UNIQUE,
  github_username TEXT,
  encrypted_github_token TEXT,
  email_verified BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash TEXT UNIQUE NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  revoked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS oauth_exchange_codes (
  code TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS categories (
  slug TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  icon_key TEXT NOT NULL DEFAULT 'widgets',
  description TEXT NOT NULL DEFAULT '',
  sort_order INTEGER NOT NULL DEFAULT 100
);

CREATE TABLE IF NOT EXISTS apps (
  id TEXT PRIMARY KEY,
  github_owner TEXT NOT NULL,
  github_repo TEXT NOT NULL,
  full_name TEXT UNIQUE NOT NULL,
  package_name TEXT,
  name TEXT NOT NULL,
  tagline TEXT NOT NULL DEFAULT '',
  description TEXT NOT NULL DEFAULT '',
  category_slug TEXT NOT NULL REFERENCES categories(slug) ON UPDATE CASCADE DEFAULT 'utilities',
  developer_name TEXT NOT NULL,
  developer_url TEXT NOT NULL,
  developer_avatar_url TEXT,
  icon_url TEXT,
  screenshots JSONB NOT NULL DEFAULT '[]'::jsonb,
  video_url TEXT,
  license_spdx TEXT,
  stars INTEGER NOT NULL DEFAULT 0,
  forks INTEGER NOT NULL DEFAULT 0,
  open_issues INTEGER NOT NULL DEFAULT 0,
  topics TEXT[] NOT NULL DEFAULT '{}',
  homepage_url TEXT,
  repo_url TEXT NOT NULL,
  latest_version TEXT,
  latest_tag TEXT,
  release_date TIMESTAMPTZ,
  repo_updated_at TIMESTAMPTZ,
  apk_download_url TEXT,
  apk_file_name TEXT,
  apk_size_bytes BIGINT NOT NULL DEFAULT 0,
  apk_sha256 TEXT,
  min_sdk INTEGER,
  target_sdk INTEGER,
  permissions JSONB NOT NULL DEFAULT '[]'::jsonb,
  changelog TEXT NOT NULL DEFAULT '',
  download_available BOOLEAN NOT NULL DEFAULT FALSE,
  is_featured BOOLEAN NOT NULL DEFAULT FALSE,
  is_hidden_gem BOOLEAN NOT NULL DEFAULT FALSE,
  is_dev_pick BOOLEAN NOT NULL DEFAULT FALSE,
  discovery_bucket TEXT NOT NULL DEFAULT 'curated',
  discovered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'archived', 'blocked'))
);

CREATE INDEX IF NOT EXISTS idx_apps_category ON apps(category_slug);
CREATE INDEX IF NOT EXISTS idx_apps_stars ON apps(stars DESC);
CREATE INDEX IF NOT EXISTS idx_apps_release_date ON apps(release_date DESC NULLS LAST);
CREATE INDEX IF NOT EXISTS idx_apps_discovered_at ON apps(discovered_at DESC);
CREATE INDEX IF NOT EXISTS idx_apps_status ON apps(status);

CREATE TABLE IF NOT EXISTS app_releases (
  id TEXT PRIMARY KEY,
  app_id TEXT NOT NULL REFERENCES apps(id) ON DELETE CASCADE,
  tag_name TEXT NOT NULL,
  version_name TEXT NOT NULL,
  release_notes TEXT NOT NULL DEFAULT '',
  published_at TIMESTAMPTZ,
  assets JSONB NOT NULL DEFAULT '[]'::jsonb,
  UNIQUE(app_id, tag_name)
);

CREATE INDEX IF NOT EXISTS idx_app_releases_app ON app_releases(app_id, published_at DESC);

CREATE TABLE IF NOT EXISTS user_favorites (
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  app_id TEXT NOT NULL REFERENCES apps(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, app_id)
);

CREATE TABLE IF NOT EXISTS user_collections (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  is_public BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS collection_items (
  collection_id TEXT NOT NULL REFERENCES user_collections(id) ON DELETE CASCADE,
  app_id TEXT NOT NULL REFERENCES apps(id) ON DELETE CASCADE,
  added_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (collection_id, app_id)
);

CREATE TABLE IF NOT EXISTS user_reviews (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  app_id TEXT NOT NULL REFERENCES apps(id) ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  title TEXT NOT NULL DEFAULT '',
  body TEXT NOT NULL DEFAULT '',
  app_version TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, app_id)
);

CREATE INDEX IF NOT EXISTS idx_reviews_app ON user_reviews(app_id, created_at DESC);

CREATE TABLE IF NOT EXISTS user_preferences (
  user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  theme_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  settings_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  theme_updated_at_ms BIGINT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE user_preferences ADD COLUMN IF NOT EXISTS theme_updated_at_ms BIGINT;

CREATE TABLE IF NOT EXISTS user_download_history (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  app_id TEXT NOT NULL REFERENCES apps(id) ON DELETE CASCADE,
  version TEXT NOT NULL,
  sha256_verified BOOLEAN NOT NULL DEFAULT FALSE,
  downloaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS sync_runs (
  id TEXT PRIMARY KEY,
  trigger_type TEXT NOT NULL,
  status TEXT NOT NULL,
  apps_discovered INTEGER NOT NULL DEFAULT 0,
  apps_updated INTEGER NOT NULL DEFAULT 0,
  rate_limit_remaining INTEGER,
  error_log TEXT,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  finished_at TIMESTAMPTZ
);
