import 'dart:async';
import '../../core/effects/fx_widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../core/animations/kadak_animations.dart';
import '../../core/config/app_config.dart';
import '../../core/logic/catalog_logic.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/kadak_power_features.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/ui_themes/theme_components.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/widgets/kadak_empty_state.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../kadak2027/kadak2027_logic.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  const SearchScreen({super.key, this.initialCategory});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _queryCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _searchFocused = false;
  final SpeechToText _speech = SpeechToText();
  Timer? _debounce;
  Timer? _localDebounce;
  String _debouncedQuery = '';
  int _searchGeneration = 0;

  List<String> _history = [];
  List<StoreApp> _liveRemoteResults = [];
  bool _searchingRemote = false;
  bool _listening = false;
  int _deviceSdk = 34;

  String? _selectedCategory;
  String? _selectedLicense;
  double? _maxSizeMb;
  int? _maxMinSdk;
  bool _downloadableOnly = false;
  bool _playStoreOnly = false;
  String _formFactor = 'all'; // #34: all | tv | tablet
  String _sortBy = 'popular';

  static const _licenses = [
    'MIT',
    'GPL-3.0',
    'Apache-2.0',
    'AGPL-3.0',
    'GPL-2.0',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _searchFocus.addListener(() {
      if (mounted) setState(() => _searchFocused = _searchFocus.hasFocus);
    });
    _init();
  }

  Future<void> _init() async {
    final hist = await ref.read(localDbProvider).getSearchHistory();
    final sdk = await ref.read(platformServiceProvider).getDeviceSdk();
    if (mounted) {
      setState(() {
        _history = hist;
        _deviceSdk = sdk;
      });
    }
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != oldWidget.initialCategory &&
        widget.initialCategory != null) {
      setState(() => _selectedCategory = widget.initialCategory);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _localDebounce?.cancel();
    _queryCtrl.dispose();
    _searchFocus.dispose();
    _speech.stop();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    // Local filtering is debounced too: rebuilding + re-scoring the
    // whole catalog on every keystroke is the search-screen jank.
    // The text field itself updates instantly; results follow ~160ms
    // after typing pauses. Remote search keeps its longer debounce.
    _localDebounce?.cancel();
    _localDebounce = Timer(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _debouncedQuery = value);
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 420), () {
      if (!mounted) return;
      if (value.trim().length >= 2) {
        _performLiveSearch(value.trim());
      } else {
        _searchGeneration++;
        setState(() => _liveRemoteResults = []);
      }
    });
  }

  Future<void> _performLiveSearch(String query) async {
    final generation = ++_searchGeneration;
    await ref.read(localDbProvider).addSearchQuery(query);
    final hist = await ref.read(localDbProvider).getSearchHistory();
    if (!mounted || generation != _searchGeneration) return;
    setState(() {
      _history = hist;
      _debouncedQuery = query;
      _searchingRemote = true;
    });
    try {
      final backend = ref.read(backendApiProvider);
      List<StoreApp> results;
      if (backend.isConfigured) {
        try {
          final res = await backend.queryApps(
            q: query,
            category: _selectedCategory,
            license: _selectedLicense,
            maxSizeMb: _maxSizeMb,
            minSdk: _maxMinSdk,
            downloadableOnly: _downloadableOnly,
            sort: _sortBy,
          );
          results = res.items;
        } catch (_) {
          results = await ref
              .read(githubApiProvider)
              .searchLiveRepositories(query);
        }
      } else {
        results = await ref
            .read(githubApiProvider)
            .searchLiveRepositories(query);
      }
      // Drop stale responses: a slower earlier query must not
      // overwrite results for the query now in the field.
      if (mounted && generation == _searchGeneration) {
        setState(() {
          _liveRemoteResults = results;
          _searchingRemote = false;
        });
      }
    } catch (_) {
      if (mounted && generation == _searchGeneration) {
        setState(() => _searchingRemote = false);
      }
    }
  }

  Future<void> _toggleVoiceSearch() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _listening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Speech recognition unavailable or microphone permission denied.',
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() => _listening = true);
    await _speech.listen(
      // ignore: deprecated_member_use
      localeId: 'hi_IN',
      onResult: (res) {
        if (!mounted) return;
        _queryCtrl.text = res.recognizedWords;
        if (res.finalResult) {
          setState(() => _listening = false);
          _performLiveSearch(res.recognizedWords);
        } else {
          _onQueryChanged(res.recognizedWords);
        }
      },
    );
  }

  List<StoreApp> _filteredResults(List<StoreApp> cached) {
    // Duplicate-safe merge (same repo, different ids collapse); cached
    // catalog entries win over live results, as before.
    final merged = dedupeCatalogApps([_liveRemoteResults, cached]);
    final q = _debouncedQuery.trim().toLowerCase();
    final scores = <String, int>{};
    // 2027 Hinglish search: "camera wala app" / "gaana sunne
    // wala" jaise sawal bhi catalog se sahi app laayein.
    final hinglishIds = q.isEmpty
        ? const <String>{}
        : hinglishSearch(merged, q).map((a) => a.id).toSet();
    var list = merged.where((a) {
      if (q.isNotEmpty) {
        var s = smartMatchScore(a, q);
        if (hinglishIds.contains(a.id)) s += 50;
        if (s <= 0) return false;
        scores[a.id] = s;
      }
      if (_selectedCategory != null && a.category != _selectedCategory) {
        return false;
      }
      if (_selectedLicense != null &&
          (a.license ?? '').toLowerCase() != _selectedLicense!.toLowerCase()) {
        return false;
      }
      if (_maxSizeMb != null &&
          (a.apkSizeBytes <= 0 || a.apkSizeBytes > _maxSizeMb! * 1024 * 1024)) {
        return false;
      }
      if (_maxMinSdk != null && a.minSdk != null && a.minSdk! > _maxMinSdk!) {
        return false;
      }
      if (_downloadableOnly && !a.downloadAvailable) return false;
      if (_playStoreOnly && a.playStoreUrl == null) return false;
      if (!matchesFormFactor(a, _formFactor)) return false;
      return true;
    }).toList();

    if (q.isNotEmpty) {
      list.sort((a, b) => (scores[b.id] ?? 0).compareTo(scores[a.id] ?? 0));
      return list;
    }

    final sort = switch (_sortBy) {
      'latest' => CatalogSort.newest,
      'updated' => CatalogSort.recentlyUpdated,
      'rating' => CatalogSort.rating,
      'name' => CatalogSort.nameAZ,
      _ => CatalogSort.popularity,
    };
    return sortCatalogApps(list, sort);
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.surfaceAlt,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filters & Sorting',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _selectedCategory = null;
                          _selectedLicense = null;
                          _maxSizeMb = null;
                          _maxMinSdk = null;
                          _downloadableOnly = false;
                          _playStoreOnly = false;
                          _sortBy = 'popular';
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Sort By', style: Theme.of(ctx).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in const {
                      'popular': 'Popularity',
                      'latest': 'Latest Release',
                      'updated': 'Recently Updated',
                      'rating': 'Highest Rated',
                      'name': 'Name A–Z',
                    }.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: _sortBy == entry.key,
                        onSelected: (_) {
                          setModalState(() {});
                          setState(() => _sortBy = entry.key);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Category', style: Theme.of(ctx).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: AppConfig.defaultCategories.map((c) {
                    final slug = c['slug'] as String;
                    return ChoiceChip(
                      label: Text(c['name'] as String),
                      selected: _selectedCategory == slug,
                      onSelected: (sel) {
                        setModalState(() {});
                        setState(() => _selectedCategory = sel ? slug : null);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text('License', style: Theme.of(ctx).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _licenses.map((lic) {
                    return ChoiceChip(
                      label: Text(lic),
                      selected: _selectedLicense == lic,
                      onSelected: (sel) {
                        setModalState(() {});
                        setState(() => _selectedLicense = sel ? lic : null);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text('Max APK Size', style: Theme.of(ctx).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [10.0, 25.0, 50.0].map((mb) {
                    return ChoiceChip(
                      label: Text('< ${mb.toInt()} MB'),
                      selected: _maxSizeMb == mb,
                      onSelected: (sel) {
                        setModalState(() {});
                        setState(() => _maxSizeMb = sel ? mb : null);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Android Compatibility',
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('This Device (SDK <= $_deviceSdk)'),
                      selected: _maxMinSdk == _deviceSdk,
                      onSelected: (sel) {
                        setModalState(() {});
                        setState(() => _maxMinSdk = sel ? _deviceSdk : null);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Android 8+ (SDK 26)'),
                      selected: _maxMinSdk == 26,
                      onSelected: (sel) {
                        setModalState(() {});
                        setState(() => _maxMinSdk = sel ? 26 : null);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Direct APK Downloads Only'),
                  value: _downloadableOnly,
                  onChanged: (v) {
                    setModalState(() {});
                    setState(() => _downloadableOnly = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available on Google Play Store'),
                  value: _playStoreOnly,
                  onChanged: (v) {
                    setModalState(() {});
                    setState(() => _playStoreOnly = v);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allKnownApps = ref.watch(
      catalogProvider.select((c) => c.allKnownApps),
    );
    final catalogError = ref.watch(catalogProvider.select((c) => c.error));
    final favoriteIds = ref.watch(catalogProvider.select((c) => c.favoriteIds));
    final installedPackages = ref.watch(
      catalogProvider.select((c) => c.installedPackages),
    );
    final hapticFeedback = ref.watch(
      settingsProvider.select((p) => p.hapticFeedback),
    );
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);
    final results = _filteredResults(allKnownApps);
    final heroIndexes = firstOccurrenceIndexes(results);
    final alternatives = findOpenSourceAlternatives(
      _debouncedQuery,
      allKnownApps,
    );

    final searchRadius = switch (tokens.premiumColorTheme) {
      PremiumColorTheme.cupertinoStore => 14.0,
      PremiumColorTheme.playMaterial => 28.0,
      PremiumColorTheme.neonArena => 16.0,
      PremiumColorTheme.softCloud => 22.0,
      PremiumColorTheme.paperCraft => 10.0,
      PremiumColorTheme.claymorphism => 999.0,
      _ => tokens.premiumColorTheme.searchRadius,
    };
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: UiThemePageHeader(title: 'Search'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SiriGlowBorder(
                    borderRadius: searchRadius,
                    trigger: _searchFocused,
                    child: KadakNeonBorderCard(
                      active: _searchFocused || _listening,
                      borderRadius: searchRadius,
                      borderWidth: 1.6,
                      child: TextField(
                        focusNode: _searchFocus,
                        controller: _queryCtrl,
                        onChanged: _onQueryChanged,
                        onSubmitted: _performLiveSearch,
                        decoration: InputDecoration(
                          hintText: _listening
                              ? 'Sun rahi hoon... bolo'
                              : 'Hinglish mein dhundho — camera wala app...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_queryCtrl.text.isNotEmpty)
                                IconButton(
                                  onPressed: () {
                                    _queryCtrl.clear();
                                    _debounce?.cancel();
                                    _localDebounce?.cancel();
                                    _searchGeneration++;
                                    setState(() {
                                      _debouncedQuery = '';
                                      _liveRemoteResults = [];
                                      _searchingRemote = false;
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                ),
                              IconButton(
                                tooltip: 'Voice search',
                                onPressed: _toggleVoiceSearch,
                                icon: Icon(
                                  _listening
                                      ? Icons.mic_rounded
                                      : Icons.mic_none_rounded,
                                  color: _listening
                                      ? tokens.danger
                                      : tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Compare Apps',
                  onPressed: () => context.push('/compare'),
                  icon: const Icon(Icons.compare_arrows_rounded),
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: 'Filters',
                  onPressed: _openFilterSheet,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
          ),
          SizedBox(
            height: kadakScaledRailHeight(38, textScaler),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                for (final ff in const {
                  'all': 'All Devices',
                  'tv': 'Android TV',
                  'tablet': 'Tablet / Fold',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(ff.value),
                      visualDensity: VisualDensity.compact,
                      selected: _formFactor == ff.key,
                      onSelected: (_) => setState(() => _formFactor = ff.key),
                    ),
                  ),
              ],
            ),
          ),
          if (alternatives.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
              child: KadakSurface(
                padding: const EdgeInsets.all(10),
                borderColor: tokens.secondary.withValues(alpha: 0.45),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Free Open-Source Alternatives for "${_debouncedQuery.trim()}"',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: alternatives
                          .map(
                            (alt) => ActionChip(
                              label: Text(
                                alt.name,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  context.push('/app/${alt.id}', extra: alt),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          if (_selectedCategory != null ||
              _selectedLicense != null ||
              _maxSizeMb != null ||
              _downloadableOnly)
            SizedBox(
              height: kadakScaledRailHeight(40, textScaler),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  if (_selectedCategory != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        label: Text('Category: $_selectedCategory'),
                        onDeleted: () =>
                            setState(() => _selectedCategory = null),
                      ),
                    ),
                  if (_selectedLicense != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        label: Text(_selectedLicense!),
                        onDeleted: () =>
                            setState(() => _selectedLicense = null),
                      ),
                    ),
                  if (_maxSizeMb != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        label: Text('< ${_maxSizeMb!.toInt()} MB'),
                        onDeleted: () => setState(() => _maxSizeMb = null),
                      ),
                    ),
                  if (_downloadableOnly)
                    InputChip(
                      label: const Text('APK Ready'),
                      onDeleted: () =>
                          setState(() => _downloadableOnly = false),
                    ),
                ],
              ),
            ),
          if (_queryCtrl.text.isEmpty)
            SizedBox(
              height: kadakScaledRailHeight(40, textScaler),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  for (final need in const [
                    'No login notes',
                    'Ad-free video',
                    'Offline maps',
                    'Privacy password',
                    'Music player',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        avatar: Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: tokens.secondary,
                        ),
                        label: Text(need),
                        onPressed: () {
                          _queryCtrl.text = need;
                          _onQueryChanged(need);
                        },
                      ),
                    ),
                ],
              ),
            ),
          if (_queryCtrl.text.isEmpty && _history.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: KadakSurface(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Searches',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(localDbProvider)
                                .clearSearchHistory();
                            if (mounted) setState(() => _history = []);
                          },
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: _history.take(8).map((q) {
                        return ActionChip(
                          avatar: const Icon(Icons.history_rounded, size: 15),
                          label: Text(q),
                          onPressed: () {
                            _queryCtrl.text = q;
                            _performLiveSearch(q);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          if (_searchingRemote) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: results.isEmpty
                ? (catalogError != null && allKnownApps.isEmpty)
                      ? KadakEmptyState(
                          kind: KadakEmptyKind.offline,
                          detail: catalogError,
                          onAction: () =>
                              ref.read(catalogProvider.notifier).refreshFeed(),
                        )
                      : KadakEmptyState(
                          kind: KadakEmptyKind.noSearchResults,
                          detail: _queryCtrl.text.trim().isEmpty
                              ? null
                              : _queryCtrl.text.trim(),
                          onAction: () {
                            _queryCtrl.clear();
                            setState(() {
                              _debouncedQuery = '';
                              _liveRemoteResults = [];
                              _selectedCategory = null;
                              _selectedLicense = null;
                              _downloadableOnly = false;
                              _playStoreOnly = false;
                            });
                          },
                          secondaryLabel: 'Saare Apps Dekho',
                          onSecondary: () => context.go('/discover'),
                        )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                    physics: const BouncingScrollPhysics(),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final app = results[idx];
                      final installed = app.packageName != null
                          ? installedPackages[app.packageName!]
                          : null;
                      return KadakPerspectiveRollItem(
                        key: ValueKey('search-${app.id}'),
                        child: KadakScrollReveal(
                          index: idx,
                          child: AppCard(
                            app: app,
                            enableHero: heroIndexes.contains(idx),
                            isFavorite: favoriteIds.contains(app.id),
                            isInstalled: installed != null,
                            enableHaptics: hapticFeedback,
                            onFavoriteTap: () => ref
                                .read(catalogProvider.notifier)
                                .toggleFavorite(app.id),
                            onQuickInstallTap: () {
                              ref
                                  .read(downloadManagerProvider.notifier)
                                  .enqueueAppDownload(app);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Queued ${app.name} APK download.',
                                  ),
                                ),
                              );
                            },
                            onTap: () =>
                                context.push('/app/${app.id}', extra: app),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
