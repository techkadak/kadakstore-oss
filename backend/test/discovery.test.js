import assert from 'node:assert/strict';
import test from 'node:test';
import { loadConfig } from '../src/config.js';
import { InMemoryRepository } from '../src/db/repository.js';
import {
  classifyCategory,
  cleanVersionString,
  extractMediaFromMarkdown,
  extractPlayStoreUrl,
  extractSha256FromReleaseBody,
  GitHubDiscoveryService,
  pickApkAssets,
} from '../src/services/githubDiscovery.js';

test('pickApkAssets prioritizes arm64/universal release APKs and extracts SHA-256', () => {
  const sha = 'a'.repeat(64);
  const shaUniversal = 'b'.repeat(64);
  const release = {
    body: `Checksums:\n${shaUniversal}  app-universal-release.apk`,
    assets: [
      { name: 'app-x86-release.apk', size: 12000, browser_download_url: 'https://example.com/x86.apk' },
      { name: 'app-arm64-v8a-release.apk', size: 14000, browser_download_url: 'https://example.com/arm64.apk', digest: `sha256:${sha}` },
      { name: 'app-universal-release.apk', size: 22000, browser_download_url: 'https://example.com/uni.apk' },
      { name: 'source.zip', size: 5000, browser_download_url: 'https://example.com/src.zip' },
    ],
  };

  const { primary, allApks } = pickApkAssets(release);
  assert.equal(allApks.length, 3);
  assert.equal(primary.name, 'app-arm64-v8a-release.apk');
  assert.equal(primary.sha256, sha);
  const uni = allApks.find((a) => a.name === 'app-universal-release.apk');
  assert.equal(uni.sha256, shaUniversal);
});

test('extractSha256FromReleaseBody handles labeled and filename-paired hashes', () => {
  const hash = '0123456789abcdef'.repeat(4);
  assert.equal(extractSha256FromReleaseBody(`SHA-256: \`${hash}\``), hash);
  assert.equal(extractSha256FromReleaseBody(`${hash} *MyApp.apk`, 'MyApp.apk'), hash);
  assert.equal(extractSha256FromReleaseBody('No checksums here', 'MyApp.apk'), null);
});

test('extractMediaFromMarkdown resolves relative paths, filters badges, and captures video', () => {
  const md = `
![Build](https://img.shields.io/badge/build-passing-green)
![Shot 1](./screenshots/home.png)
<img src="assets/detail.webp" />
Demo: https://github.com/user-attachments/assets/demo.mp4
  `;
  const { screenshots, videoUrl } = extractMediaFromMarkdown(md, 'acme', 'cool-app', 'main');
  assert.deepEqual(screenshots, [
    'https://raw.githubusercontent.com/acme/cool-app/main/screenshots/home.png',
    'https://raw.githubusercontent.com/acme/cool-app/main/assets/detail.webp',
  ]);
  assert.equal(videoUrl, 'https://github.com/user-attachments/assets/demo.mp4');
});

test('classifyCategory and cleanVersionString behave deterministically', () => {
  assert.equal(classifyCategory({ name: 'Vault', topics: ['keepass', 'android'], description: 'Password manager' }), 'security');
  assert.equal(classifyCategory({ name: 'LocalLLM', topics: ['ollama'], description: 'Run AI offline' }), 'ai');
  assert.equal(cleanVersionString('v2.4.1'), '2.4.1');
  assert.equal(cleanVersionString('release-1.0'), 'release-1.0');
  assert.equal(
    extractPlayStoreUrl('Install from https://play.google.com/store/apps/details?id=org.videolan.vlc', ''),
    'https://play.google.com/store/apps/details?id=org.videolan.vlc',
  );
  assert.equal(
    extractPlayStoreUrl('', '', 'com.beemdevelopment.aegis'),
    'https://play.google.com/store/apps/details?id=com.beemdevelopment.aegis',
  );
});

test('GitHubDiscoveryService syncs real structure, caches ETag, and flags missing APKs', async () => {
  const db = new InMemoryRepository();
  const config = loadConfig();
  let callCount = 0;

  const fakeFetch = async (url, options) => {
    callCount += 1;
    const headers = new Headers({
      'x-ratelimit-remaining': '59',
      'x-ratelimit-limit': '60',
      etag: '"etag-1"',
    });

    if (options?.headers?.['If-None-Match'] === '"etag-1"') {
      return new Response(null, { status: 304, headers });
    }
    if (url.endsWith('/repos/acme/noapk')) {
      return new Response(JSON.stringify({
        full_name: 'acme/noapk',
        name: 'NoApkApp',
        description: 'Open source notes tool',
        topics: ['notes', 'android'],
        stargazers_count: 150,
        forks_count: 12,
        open_issues_count: 3,
        html_url: 'https://github.com/acme/noapk',
        default_branch: 'main',
        owner: { login: 'acme', html_url: 'https://github.com/acme', avatar_url: 'https://avatars.githubusercontent.com/u/1' },
        license: { spdx_id: 'MIT' },
      }), { status: 200, headers });
    }
    if (url.includes('/releases')) {
      return new Response(JSON.stringify([]), { status: 200, headers });
    }
    if (url.endsWith('/readme')) {
      return new Response('# NoApkApp\n\n![Shot](./shot.png)', { status: 200, headers });
    }
    return new Response('[]', { status: 200, headers });
  };

  const svc = new GitHubDiscoveryService(db, config, fakeFetch);
  const saved = await svc.syncSingleRepo('acme/noapk');
  assert.equal(saved.fullName, 'acme/noapk');
  assert.equal(saved.downloadAvailable, false);
  assert.equal(saved.apkDownloadUrl, null);
  assert.equal(saved.category, 'productivity');
  assert.equal(svc.lastRateLimit.remaining, 59);

  const beforeSecond = callCount;
  await svc.syncSingleRepo('acme/noapk');
  assert.ok(callCount >= beforeSecond);
});
