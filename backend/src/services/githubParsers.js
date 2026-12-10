const CATEGORY_KEYWORDS = [
  { slug: 'ai', keywords: ['ai', 'llm', 'gpt', 'ollama', 'llama', 'whisper', 'ml', 'neural', 'gemini', 'openai'] },
  { slug: 'security', keywords: ['password', '2fa', 'totp', 'otp', 'vpn', 'firewall', 'dns', 'encrypt', 'privacy', 'vault', 'auth', 'keepass', 'aegis'] },
  { slug: 'music', keywords: ['music', 'audio', 'podcast', 'mp3', 'flac', 'subsonic', 'spotify', 'youtube-music', 'radio', 'player', 'lyrics'] },
  { slug: 'photography', keywords: ['camera', 'photo', 'gallery', 'raw', 'exif', 'image-editor'] },
  { slug: 'education', keywords: ['flashcard', 'study', 'learn', 'anki', 'dictionary', 'language', 'school', 'math', 'ebook'] },
  { slug: 'customization', keywords: ['launcher', 'wallpaper', 'theme', 'icon-pack', 'weather', 'island', 'widget', 'material-you'] },
  { slug: 'productivity', keywords: ['note', 'notes', 'pdf', 'markdown', 'rss', 'reader', 'todo', 'task', 'calendar', 'share', 'localsend', 'office'] },
  { slug: 'tools', keywords: ['package', 'installer', 'apk', 'terminal', 'ssh', 'git', 'adb', 'debug', 'developer', 'obtainium', 'fdroid'] },
];

export function classifyCategory(repo, hintCategory = null) {
  if (hintCategory) return hintCategory;
  const haystack = [
    repo.name || '',
    repo.description || '',
    ...(Array.isArray(repo.topics) ? repo.topics : []),
  ]
    .join(' ')
    .toLowerCase();

  for (const rule of CATEGORY_KEYWORDS) {
    if (rule.keywords.some((kw) => haystack.includes(kw))) {
      return rule.slug;
    }
  }
  return 'utilities';
}

export function extractSha256FromReleaseBody(body, apkFileName = '') {
  if (!body) return null;
  const text = String(body);
  if (apkFileName) {
    const escaped = apkFileName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const pairedBefore = new RegExp(`([a-fA-F0-9]{64})\\s+[\\*]?${escaped}`, 'i').exec(text);
    if (pairedBefore) return pairedBefore[1].toLowerCase();
    const pairedAfter = new RegExp(`${escaped}[^\\n]*?([a-fA-F0-9]{64})`, 'i').exec(text);
    if (pairedAfter) return pairedAfter[1].toLowerCase();
  }
  const labeled = /sha-?256\s*[:=]\s*`?([a-fA-F0-9]{64})`?/i.exec(text);
  if (labeled) return labeled[1].toLowerCase();
  return null;
}

export function scoreApkAsset(name = '') {
  const lower = name.toLowerCase();
  if (!lower.endsWith('.apk')) return -1;
  let score = 10;
  if (lower.includes('arm64-v8a') || lower.includes('arm64')) score += 50;
  else if (lower.includes('universal')) score += 45;
  else if (lower.includes('armeabi-v7a')) score += 20;
  else if (lower.includes('x86')) score -= 10;
  if (lower.includes('release') || lower.includes('signed')) score += 15;
  if (lower.includes('debug') || lower.includes('unsigned') || lower.includes('foss-debug')) score -= 30;
  return score;
}

export function pickApkAssets(release) {
  const rawAssets = Array.isArray(release?.assets) ? release.assets : [];
  const apks = rawAssets
    .filter((a) => typeof a?.name === 'string' && a.name.toLowerCase().endsWith('.apk'))
    .map((a) => {
      const digestMatch = typeof a.digest === 'string' ? /^sha256:([a-fA-F0-9]{64})$/i.exec(a.digest) : null;
      const bodyHash = extractSha256FromReleaseBody(release.body, a.name);
      return {
        name: a.name,
        downloadUrl: a.browser_download_url,
        sizeBytes: Number(a.size || 0),
        contentType: a.content_type || 'application/vnd.android.package-archive',
        sha256: digestMatch ? digestMatch[1].toLowerCase() : bodyHash,
        score: scoreApkAsset(a.name),
      };
    })
    .sort((a, b) => b.score - a.score);

  return {
    primary: apks[0] || null,
    allApks: apks.map(({ score: _score, ...rest }) => rest),
  };
}

export function extractMediaFromMarkdown(markdown, owner, repo, branch = 'main') {
  if (!markdown) return { screenshots: [], videoUrl: null };
  const screenshots = [];
  let videoUrl = null;

  const resolveUrl = (raw) => {
    if (!raw) return null;
    const trimmed = raw.trim().replace(/^<|>$/g, '');
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed.replace('github.com/', 'raw.githubusercontent.com/').replace('/blob/', '/');
    }
    const clean = trimmed.replace(/^\.?\//, '');
    return `https://raw.githubusercontent.com/${owner}/${repo}/${branch}/${clean}`;
  };

  const isUsefulImage = (url) => {
    if (!url) return false;
    const lower = url.toLowerCase();
    if (
      lower.includes('shields.io') ||
      lower.includes('badge') ||
      lower.includes('github.com/workflows') ||
      lower.includes('actions/workflows') ||
      lower.includes('ko-fi.com') ||
      lower.includes('buymeacoffee') ||
      lower.includes('paypal') ||
      lower.includes('patreon') ||
      lower.includes('liberapay') ||
      lower.includes('weblate') ||
      lower.includes('star-history') ||
      lower.endsWith('.svg')
    ) {
      return false;
    }
    return /\.(png|jpg|jpeg|webp|gif)(\?.*)?$/i.test(lower) || lower.includes('user-images.githubusercontent.com') || lower.includes('github.com/user-attachments/assets');
  };

  const mdImgRegex = /!\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g;
  const htmlImgRegex = /<img[^>]+src=["']([^"']+)["']/gi;
  const videoRegex = /(https?:\/\/[^\s"'<>]+\.(?:mp4|webm))(?:\?[^\s"'<>]*)?/gi;

  for (const regex of [mdImgRegex, htmlImgRegex]) {
    let match;
    while ((match = regex.exec(markdown)) !== null) {
      const resolved = resolveUrl(match[1]);
      if (isUsefulImage(resolved) && !screenshots.includes(resolved)) {
        screenshots.push(resolved);
      }
      if (screenshots.length >= 10) break;
    }
  }

  const videoMatch = videoRegex.exec(markdown);
  if (videoMatch) {
    videoUrl = videoMatch[1];
  }

  return { screenshots, videoUrl };
}

export function cleanVersionString(tag = '') {
  return String(tag).trim().replace(/^v(?=\d)/i, '') || '0.0.0';
}

export function extractPlayStoreUrl(markdown, homepage = '', explicitPackageId = null) {
  if (explicitPackageId && /^[a-zA-Z0-9_]+(\.[a-zA-Z0-9_]+)+$/.test(explicitPackageId)) {
    return `https://play.google.com/store/apps/details?id=${explicitPackageId}`;
  }
  const combined = `${homepage || ''}\n${markdown || ''}`;
  const match = /https?:\/\/play\.google\.com\/store\/apps\/details\?id=([a-zA-Z0-9._]+)/i.exec(combined);
  if (match) {
    return `https://play.google.com/store/apps/details?id=${match[1]}`;
  }
  return null;
}
