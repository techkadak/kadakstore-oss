import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';
import test from 'node:test';
import { REPO_ROOT } from '../src/config.js';

test('schema.sql and catalog JSON manifests are well-formed', async () => {
  const schema = await fs.readFile(path.join(REPO_ROOT, 'backend', 'src', 'db', 'schema.sql'), 'utf8');
  for (const table of [
    'users',
    'refresh_tokens',
    'oauth_exchange_codes',
    'categories',
    'apps',
    'app_releases',
    'user_favorites',
    'user_collections',
    'collection_items',
    'user_reviews',
    'user_preferences',
    'user_download_history',
    'sync_runs',
  ]) {
    assert.ok(schema.includes(`CREATE TABLE IF NOT EXISTS ${table}`), `Missing table ${table}`);
  }

  const categories = JSON.parse(await fs.readFile(path.join(REPO_ROOT, 'catalog', 'categories.json'), 'utf8'));
  assert.equal(categories.length, 9);

  const curated = JSON.parse(await fs.readFile(path.join(REPO_ROOT, 'catalog', 'curated_repos.json'), 'utf8'));
  assert.ok(curated.length >= 15);
  for (const item of curated) {
    assert.match(item.repo, /^[a-zA-Z0-9._-]+\/[a-zA-Z0-9._-]+$/);
  }
});
