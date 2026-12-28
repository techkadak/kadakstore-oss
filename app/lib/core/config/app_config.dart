class AppConfig {
  static const String appName = 'KadakStore OSS';
  static const String packageId = 'com.techkadak.kadakstore';
  static const String githubOwner = 'techkadak';
  static const String githubRepo = 'kadakstore-oss';
  static const String githubRepoUrl =
      'https://github.com/techkadak/kadakstore-oss';
  // Asal Tech Kadak links (Phase 4 mein saaf kiye: YouTube pehle galat
  // handle par tha, Instagram link mein tracking token tha).
  static const String youtubeUrl = 'https://www.youtube.com/@techkadak';
  static const String instagramUrl = 'https://www.instagram.com/techkadak';
  static const String telegramUrl = 'https://t.me/techkadak';
  static const String websiteUrl = 'https://techkadak.co.in/';
  static const String founderName = 'Rohit Saini';
  static const String founderRole = 'Founder & Developer';
  static const String licenseName = 'MIT License';
  static const String dailyRadarCdnUrl =
      'https://cdn.jsdelivr.net/gh/techkadak/kadakstore-oss@main/catalog/daily-radar.json';
  static const String dailyRadarRawUrl =
      'https://raw.githubusercontent.com/techkadak/kadakstore-oss/main/catalog/daily-radar.json';
  // v3.15.0: app seedha website se connect — techkadak.co.in ka
  // catalog.json sabse pehle (website par naya app aate hi app mein
  // bhi, daily trendingTop3 crown ke saath). Website na mile toh
  // purane repo CDN/raw fallback, phir bundled asset + cache.
  static const String appCatalogWebsiteUrl =
      'https://techkadak.co.in/catalog.json';
  static const String appCatalogCdnUrl =
      'https://cdn.jsdelivr.net/gh/techkadak/kadakstore-oss@main/catalog/app-catalog.json';
  static const String appCatalogRawUrl =
      'https://raw.githubusercontent.com/techkadak/kadakstore-oss/main/catalog/app-catalog.json';

  /// Catalog fetch order: website -> CDN -> raw.
  static const List<String> appCatalogUrls = [
    appCatalogWebsiteUrl,
    appCatalogCdnUrl,
    appCatalogRawUrl,
  ];
  static const String githubApiBase = 'https://api.github.com';
  static const String defaultBackendUrl = String.fromEnvironment(
    'KADAKSTORE_BACKEND_URL',
    defaultValue: '',
  );

  static const List<Map<String, dynamic>> defaultCategories = [
    {
      'slug': 'tools',
      'name': 'Tools',
      'iconKey': 'build_circle',
      'description': 'Developer & system utilities',
    },
    {
      'slug': 'productivity',
      'name': 'Productivity',
      'iconKey': 'bolt',
      'description': 'Notes, PDF, sharing & readers',
    },
    {
      'slug': 'ai',
      'name': 'AI',
      'iconKey': 'auto_awesome',
      'description': 'On-device AI & assistants',
    },
    {
      'slug': 'customization',
      'name': 'Customization',
      'iconKey': 'palette',
      'description': 'Launchers, weather & islands',
    },
    {
      'slug': 'education',
      'name': 'Education',
      'iconKey': 'school',
      'description': 'Flashcards & study apps',
    },
    {
      'slug': 'security',
      'name': 'Security',
      'iconKey': 'shield',
      'description': 'Passwords, 2FA & privacy',
    },
    {
      'slug': 'photography',
      'name': 'Photography',
      'iconKey': 'photo_camera',
      'description': 'Cameras & galleries',
    },
    {
      'slug': 'music',
      'name': 'Music',
      'iconKey': 'music_note',
      'description': 'Audio players & streaming',
    },
    {
      'slug': 'video',
      'name': 'Video',
      'iconKey': 'play_circle',
      'description': 'Video players & streaming',
    },
    {
      'slug': 'communication',
      'name': 'Communication',
      'iconKey': 'forum',
      'description': 'Chat, email & sharing',
    },
    {
      'slug': 'internet',
      'name': 'Internet',
      'iconKey': 'language',
      'description': 'Browsers, maps & news',
    },
    {
      'slug': 'games',
      'name': 'Games',
      'iconKey': 'sports_esports',
      'description': 'Open-source games',
    },
    {
      'slug': 'utilities',
      'name': 'Utilities',
      'iconKey': 'widgets',
      'description': 'File managers & everyday tools',
    },
  ];

  static const List<Map<String, dynamic>> curatedSeedRepos = [
    {
      'repo': 'ImranR98/Obtainium',
      'category': 'tools',
      'featured': true,
      'devPick': true,
    },
    {
      'repo': 'JunkFood02/Seal',
      'category': 'utilities',
      'featured': true,
      'devPick': true,
    },
    {
      'repo': 'localsend/localsend',
      'category': 'productivity',
      'featured': true,
      'devPick': true,
    },
    {
      'repo': 'a-ghorbani/pocketpal-ai',
      'category': 'ai',
      'featured': true,
      'devPick': true,
    },
    {
      'repo': 'breezy-weather/breezy-weather',
      'category': 'customization',
      'featured': true,
      'devPick': false,
    },
    {
      'repo': 'beemdevelopment/Aegis',
      'category': 'security',
      'featured': false,
      'devPick': true,
    },
    {
      'repo': 'Kunzisoft/KeePassDX',
      'category': 'security',
      'featured': false,
      'devPick': false,
    },
    {
      'repo': 'celzero/rethink-app',
      'category': 'security',
      'featured': false,
      'devPick': true,
    },
    {
      'repo': 'Monica-Pass/Monica',
      'category': 'security',
      'featured': false,
      'hiddenGem': true,
    },
    {
      'repo': 'ArtefactApp/Artefact',
      'category': 'productivity',
      'featured': false,
      'hiddenGem': true,
    },
    {
      'repo': 'mpvRex/REX-Player',
      'category': 'utilities',
      'featured': false,
      'hiddenGem': true,
    },
    {
      'repo': 'agupta07505/SmartIsland',
      'category': 'customization',
      'featured': false,
      'hiddenGem': true,
    },
    {
      'repo': 'PranshulGG/WeatherMaster',
      'category': 'customization',
      'featured': false,
      'devPick': false,
    },
    {
      'repo': 'eddyizm/tempus',
      'category': 'music',
      'featured': false,
      'hiddenGem': true,
    },
    {
      'repo': 'FossifyOrg/Gallery',
      'category': 'photography',
      'featured': false,
      'devPick': true,
    },
    {
      'repo': 'FossifyOrg/File-Manager',
      'category': 'utilities',
      'featured': false,
      'devPick': false,
    },
    {
      'repo': 'ReadYouApp/ReadYou',
      'category': 'productivity',
      'featured': false,
      'hiddenGem': true,
    },
    {
      'repo': 'ankidroid/Anki-Android',
      'category': 'education',
      'featured': false,
      'devPick': true,
    },
  ];
}
