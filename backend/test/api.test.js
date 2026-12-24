import assert from 'node:assert/strict';
import test from 'node:test';
import { createApp } from '../src/app.js';
import { loadConfig } from '../src/config.js';
import { InMemoryRepository } from '../src/db/repository.js';

async function startTestServer(extraConfig = {}, fetchImpl = fetch) {
  const db = new InMemoryRepository();
  const config = loadConfig({
    adminEmails: 'admin@techkadak.in',
    adminGithubUsernames: 'techkadak',
    syncSecret: 'test-sync-secret',
    githubOAuthClientId: 'gh_client_123',
    githubOAuthClientSecret: 'gh_secret_123',
    ...extraConfig,
  });

  await db.upsertAppWithReleases(
    {
      githubOwner: 'ImranR98',
      githubRepo: 'Obtainium',
      fullName: 'ImranR98/Obtainium',
      name: 'Obtainium',
      tagline: 'Get Android app updates straight from the source',
      description: 'Open-source Android app updater.',
      category: 'tools',
      developerName: 'ImranR98',
      developerUrl: 'https://github.com/ImranR98',
      license: 'GPL-3.0',
      stars: 9200,
      forks: 280,
      repoUrl: 'https://github.com/ImranR98/Obtainium',
      latestVersion: '1.1.40',
      latestTag: 'v1.1.40',
      releaseDate: '2026-12-01T10:00:00Z',
      apkDownloadUrl: 'https://github.com/ImranR98/Obtainium/releases/download/v1.1.40/app-arm64-v8a-release.apk',
      apkFileName: 'app-arm64-v8a-release.apk',
      apkSizeBytes: 18 * 1024 * 1024,
      apkSha256: 'c'.repeat(64),
      minSdk: 24,
      downloadAvailable: true,
      isFeatured: true,
      isDevPick: true,
      discoveryBucket: 'curated',
    },
    [
      {
        tagName: 'v1.1.40',
        versionName: '1.1.40',
        releaseNotes: 'Stability improvements',
        publishedAt: '2026-12-01T10:00:00Z',
        assets: [{ name: 'app-arm64-v8a-release.apk', sizeBytes: 18 * 1024 * 1024 }],
      },
    ],
  );

  const { app } = createApp({ db, config, fetchImpl });
  const server = await new Promise((resolve) => {
    const s = app.listen(0, '127.0.0.1', () => resolve(s));
  });
  const port = server.address().port;
  const baseUrl = `http://127.0.0.1:${port}`;
  return { server, baseUrl, db, config };
}

test('full auth, catalog, reviews, favorites, collections, preferences & admin API flow', async () => {
  const fakeGithubFetch = async (url) => {
    if (url.includes('/login/oauth/access_token')) {
      return new Response(JSON.stringify({ access_token: 'gho_fake_user_token' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    }
    if (url === 'https://api.github.com/user') {
      return new Response(JSON.stringify({
        id: 4242,
        login: 'techkadak',
        name: 'TechKadak Admin',
        avatar_url: 'https://avatars.githubusercontent.com/u/4242',
      }), { status: 200 });
    }
    if (url === 'https://api.github.com/user/emails') {
      return new Response(JSON.stringify([{ email: 'admin@techkadak.in', primary: true, verified: true }]), { status: 200 });
    }
    if (url.endsWith('/repos/beemdevelopment/Aegis')) {
      return new Response(JSON.stringify({
        full_name: 'beemdevelopment/Aegis',
        name: 'Aegis',
        description: 'Free, secure and open source 2FA app',
        topics: ['android', '2fa', 'security'],
        stargazers_count: 8500,
        forks_count: 350,
        open_issues_count: 40,
        html_url: 'https://github.com/beemdevelopment/Aegis',
        default_branch: 'master',
        owner: { login: 'beemdevelopment', html_url: 'https://github.com/beemdevelopment', avatar_url: 'https://avatars.githubusercontent.com/u/2' },
        license: { spdx_id: 'GPL-3.0' },
      }), { status: 200 });
    }
    if (url.includes('/releases')) {
      return new Response(JSON.stringify([{
        tag_name: 'v3.2.0',
        published_at: '2026-12-05T00:00:00Z',
        body: 'New release',
        assets: [{ name: 'aegis-3.2.0.apk', size: 10_000_000, browser_download_url: 'https://github.com/beemdevelopment/Aegis/releases/download/v3.2.0/aegis-3.2.0.apk', digest: `sha256:${'d'.repeat(64)}` }],
      }]), { status: 200 });
    }
    return new Response('', { status: 404 });
  };

  const { server, baseUrl } = await startTestServer({}, fakeGithubFetch);

  try {
    // 1. Health & guest catalog feed
    const healthRes = await fetch(`${baseUrl}/api/health`);
    assert.equal(healthRes.status, 200);
    const healthJson = await healthRes.json();
    assert.equal(healthJson.status, 'ok');
    assert.equal(healthJson.stats.total_apps, 1);

    const feedRes = await fetch(`${baseUrl}/api/apps/feed`);
    assert.equal(feedRes.status, 200);
    const feed = await feedRes.json();
    assert.equal(feed.spotlight.length, 1);
    assert.equal(feed.categories.length, 9);

    // 2. Register regular user + login + refresh rotation
    const regRes = await fetch(`${baseUrl}/api/auth/register`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: 'user1@example.com',
        password: 'StrongPassword123!',
        username: 'kadak_tester',
        displayName: 'Kadak Tester',
      }),
    });
    assert.equal(regRes.status, 201);
    const regJson = await regRes.json();
    assert.equal(regJson.user.role, 'user');
    assert.ok(regJson.accessToken);

    const refreshRes = await fetch(`${baseUrl}/api/auth/refresh`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ refreshToken: regJson.refreshToken }),
    });
    assert.equal(refreshRes.status, 200);
    const refreshed = await refreshRes.json();
    assert.notEqual(refreshed.refreshToken, regJson.refreshToken);

    // Old refresh token cannot be reused
    const reuseRes = await fetch(`${baseUrl}/api/auth/refresh`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ refreshToken: regJson.refreshToken }),
    });
    assert.equal(reuseRes.status, 401);

    const userHeaders = {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${refreshed.accessToken}`,
    };

    // 3. Reviews, favorites, collections, preferences
    const revRes = await fetch(`${baseUrl}/api/apps/imranr98-obtainium/reviews`, {
      method: 'POST',
      headers: userHeaders,
      body: JSON.stringify({ rating: 5, title: 'Essential', body: 'Works cleanly!', appVersion: '1.1.40' }),
    });
    assert.equal(revRes.status, 201);

    const favRes = await fetch(`${baseUrl}/api/user/favorites/imranr98-obtainium`, {
      method: 'POST',
      headers: userHeaders,
    });
    assert.equal(favRes.status, 201);

    const colRes = await fetch(`${baseUrl}/api/user/collections`, {
      method: 'POST',
      headers: userHeaders,
      body: JSON.stringify({ name: 'Daily Essentials' }),
    });
    assert.equal(colRes.status, 201);
    const colJson = await colRes.json();

    const addItemRes = await fetch(`${baseUrl}/api/user/collections/${colJson.collection.id}/items`, {
      method: 'POST',
      headers: userHeaders,
      body: JSON.stringify({ appId: 'imranr98-obtainium' }),
    });
    assert.equal(addItemRes.status, 201);

    const prefRes = await fetch(`${baseUrl}/api/user/preferences`, {
      method: 'PUT',
      headers: userHeaders,
      body: JSON.stringify({ theme: { preset: 'liquid_glass', radius: 20 } }),
    });
    assert.equal(prefRes.status, 200);

    // Persist fix: client updatedAtMs round-trip + stale sync cloud
    // theme ko purana nahi kar sakta, settings-only PUT theme na mitaye.
    const putPref = (body) => fetch(`${baseUrl}/api/user/preferences`, {
      method: 'PUT', headers: userHeaders, body: JSON.stringify(body),
    });
    let res = await putPref({ theme: { preset: 'neon' }, updatedAtMs: 2000 });
    assert.equal((await res.json()).updatedAtMs, 2000);
    res = await putPref({ theme: { preset: 'purana' }, updatedAtMs: 1000 });
    assert.equal((await res.json()).theme.preset, 'neon');
    res = await putPref({ settings: { wifiOnly: true } });
    const afterSettings = await res.json();
    assert.equal(afterSettings.theme.preset, 'neon');
    assert.equal(afterSettings.settings.wifiOnly, true);
    const getPref = await fetch(`${baseUrl}/api/user/preferences`, { headers: userHeaders });
    assert.equal((await getPref.json()).updatedAtMs, 2000);

    // 4. Regular user blocked from admin endpoints
    const forbiddenRes = await fetch(`${baseUrl}/api/admin/overview`, { headers: userHeaders });
    assert.equal(forbiddenRes.status, 403);

    // 5. GitHub OAuth admin flow -> start -> callback -> exchange -> admin submit repo
    const startRes = await fetch(`${baseUrl}/api/auth/github/start?mode=json`);
    const { authorizeUrl } = await startRes.json();
    const state = new URL(authorizeUrl).searchParams.get('state');

    const cbRes = await fetch(`${baseUrl}/api/auth/github/callback?code=gh_code_123&state=${encodeURIComponent(state)}`, {
      redirect: 'manual',
    });
    assert.equal(cbRes.status, 302);
    const location = cbRes.headers.get('location');
    const exchangeCode = new URL(location).searchParams.get('code');

    const exRes = await fetch(`${baseUrl}/api/auth/github/exchange`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ code: exchangeCode }),
    });
    assert.equal(exRes.status, 200);
    const adminSession = await exRes.json();
    assert.equal(adminSession.user.role, 'admin');

    const addRepoRes = await fetch(`${baseUrl}/api/admin/apps`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminSession.accessToken}`,
      },
      body: JSON.stringify({ fullName: 'beemdevelopment/Aegis', category: 'security', devPick: true }),
    });
    assert.equal(addRepoRes.status, 201);
    const added = await addRepoRes.json();
    assert.equal(added.app.fullName, 'beemdevelopment/Aegis');
    assert.equal(added.app.downloadAvailable, true);
    assert.equal(added.app.apkSha256, 'd'.repeat(64));

    // 6. Query filters work properly
    const filterRes = await fetch(`${baseUrl}/api/apps?category=security&downloadableOnly=true&maxSizeMb=15`);
    const filtered = await filterRes.json();
    assert.equal(filtered.total, 1);
    assert.equal(filtered.items[0].name, 'Aegis');
  } finally {
    server.close();
  }
});
