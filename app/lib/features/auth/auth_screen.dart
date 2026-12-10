// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/glass_surface.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _displayCtrl = TextEditingController();
  bool _registerMode = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _usernameCtrl.dispose();
    _displayCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = _registerMode
        ? await ref.read(authProvider.notifier).register(
              email: _emailCtrl.text.trim(),
              password: _passwordCtrl.text,
              username: _usernameCtrl.text.trim(),
              displayName: _displayCtrl.text.trim(),
            )
        : await ref.read(authProvider.notifier).login(
              _emailCtrl.text.trim(),
              _passwordCtrl.text,
            );
    if (ok && mounted) {
      await ref.read(catalogProvider.notifier).syncUserCloudData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signed in and cloud-synced!')),
        );
      }
    }
  }

  Future<void> _startGithubOAuth() async {
    final backend = ref.read(backendApiProvider);
    if (!backend.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Set your Backend API URL in Settings first to use GitHub OAuth.')),
      );
      return;
    }
    try {
      final url = await backend.getGithubAuthorizeUrl();
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('GitHub OAuth error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final catalog = ref.watch(catalogProvider);
    final backend = ref.read(backendApiProvider);
    final tokens = context.tokens;

    final favoriteApps = catalog.allKnownApps.where((a) => catalog.favoriteIds.contains(a.id)).toList();

    return KadakGradientScaffold(
      appBar: AppBar(title: Text(auth.isSignedIn ? 'Account & Cloud Sync' : 'Sign In / Cloud Sync')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          if (!auth.isSignedIn) ...[
            if (!backend.isConfigured)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: KadakSurface(
                  padding: const EdgeInsets.all(14),
                  borderColor: tokens.warning,
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, color: tokens.warning),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Guest Mode active. Configure your deployed Backend API URL in Settings to enable Email/GitHub Login & Cloud Sync.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/settings'),
                        child: const Text('Settings'),
                      ),
                    ],
                  ),
                ),
              ),
            KadakSurface(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Login')),
                      ButtonSegment(value: true, label: Text('Create Account')),
                    ],
                    selected: {_registerMode},
                    onSelectionChanged: (s) => setState(() => _registerMode = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  if (_registerMode) ...[
                    TextField(
                      controller: _usernameCtrl,
                      decoration: const InputDecoration(labelText: 'Username (letters, numbers, _)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _displayCtrl,
                      decoration: const InputDecoration(labelText: 'Display Name'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password (min 8 chars)'),
                  ),
                  if (auth.error != null) ...[
                    const SizedBox(height: 10),
                    Text(auth.error!, style: TextStyle(color: tokens.danger, fontSize: 13)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: auth.loading ? null : _submit,
                    child: auth.loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_registerMode ? 'Register' : 'Sign In'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: auth.loading ? null : _startGithubOAuth,
                    icon: const Icon(Icons.code_rounded),
                    label: const Text('Continue with GitHub OAuth'),
                  ),
                ],
              ),
            ),
          ] else ...[
            KadakSurface(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: tokens.primary.withValues(alpha: 0.2),
                    backgroundImage: auth.user?.avatarUrl != null ? NetworkImage(auth.user!.avatarUrl!) : null,
                    child: auth.user?.avatarUrl == null ? Icon(Icons.person, color: tokens.primary) : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              auth.user!.displayName,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            if (auth.user!.isAdmin) ...[
                              const SizedBox(width: 8),
                              Chip(label: const Text('ADMIN'), visualDensity: VisualDensity.compact),
                            ],
                          ],
                        ),
                        Text('@${auth.user!.username} • ${auth.user!.email ?? 'GitHub OAuth'}',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Logout',
                    onPressed: () => ref.read(authProvider.notifier).logout(),
                    icon: Icon(Icons.logout_rounded, color: tokens.danger),
                  ),
                ],
              ),
            ),
            if (auth.user!.isAdmin) ...[
              const SizedBox(height: 12),
              KadakSurface(
                padding: const EdgeInsets.all(14),
                borderColor: tokens.primary,
                onTap: () => context.push('/admin'),
                child: Row(
                  children: [
                    Icon(Icons.admin_panel_settings_rounded, color: tokens.primary),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Open Developer / Admin Console')),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ],
            if (catalog.collections.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text('Your Cloud Collections', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...catalog.collections.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: KadakSurface(
                      padding: const EdgeInsets.all(12),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.folder_special_rounded, color: tokens.primary),
                        title: Text(c.name),
                        subtitle: Text('${c.appIds.length} saved apps'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await ref.read(backendApiProvider).deleteCollection(c.id);
                            await ref.read(catalogProvider.notifier).syncUserCloudData();
                          },
                        ),
                      ),
                    ),
                  )),
            ],
          ],

          const SizedBox(height: 20),
          Text('Saved Bookmarks (${favoriteApps.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (favoriteApps.isEmpty)
            KadakSurface(
              padding: const EdgeInsets.all(16),
              child: Text('Bookmark any app to access it here offline or synced across devices.',
                  style: Theme.of(context).textTheme.bodySmall),
            )
          else
            ...favoriteApps.map((app) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    app: app,
                    compact: true,
                    isFavorite: true,
                    onFavoriteTap: () => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                    onTap: () => context.push('/app/${app.id}', extra: app),
                  ),
                )),
        ],
      ),
    );
  }
}
