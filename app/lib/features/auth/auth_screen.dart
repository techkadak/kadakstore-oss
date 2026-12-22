import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/animations/kadak_motion_tokens.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/glass_surface.dart';
import '../member_card/member_card.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> with TickerProviderStateMixin {
  final _signInEmailCtrl = TextEditingController();
  final _signInPassCtrl = TextEditingController();

  final _signUpNameCtrl = TextEditingController();
  final _signUpEmailCtrl = TextEditingController();
  final _signUpPassCtrl = TextEditingController();
  final _signUpConfirmCtrl = TextEditingController();

  late final AnimationController _flipCtrl;
  late final AnimationController _ribbonCtrl;

  bool _isSignUp = false;
  bool _obscureSignIn = true;
  bool _obscureSignUp = true;
  bool _rememberMe = true;
  bool _agreeTerms = true;
  String? _localValidationError;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 680));
    _ribbonCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12));

    final savedEmail = ref.read(settingsProvider).rememberedEmail;
    if (savedEmail.isNotEmpty) {
      _signInEmailCtrl.text = savedEmail;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_ribbonCtrl, context);
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    _ribbonCtrl.dispose();
    _signInEmailCtrl.dispose();
    _signInPassCtrl.dispose();
    _signUpNameCtrl.dispose();
    _signUpEmailCtrl.dispose();
    _signUpPassCtrl.dispose();
    _signUpConfirmCtrl.dispose();
    super.dispose();
  }

  void _toggleMode(bool toSignUp) {
    setState(() {
      _isSignUp = toSignUp;
      _localValidationError = null;
    });
    if (toSignUp) {
      _flipCtrl.forward();
    } else {
      _flipCtrl.reverse();
    }
  }

  Future<void> _submitSignIn() async {
    final email = _signInEmailCtrl.text.trim();
    final pass = _signInPassCtrl.text;
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _localValidationError = 'Please enter a valid email address.');
      return;
    }
    if (pass.isEmpty) {
      setState(() => _localValidationError = 'Please enter your password.');
      return;
    }
    setState(() => _localValidationError = null);

    await ref.read(settingsProvider.notifier).updateSettings(
          rememberedEmail: _rememberMe ? email : '',
        );

    final ok = await ref.read(authProvider.notifier).login(email, pass);
    if (ok && mounted) {
      final u = ref.read(authProvider).user;
      await ref.read(memberCardProvider.notifier).ensureCard(
            name: u?.displayName ?? email.split('@').first,
            isGuest: false,
          );
      await ref.read(catalogProvider.notifier).syncUserCloudData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Welcome back! Cloud sync is active.')),
        );
      }
    }
  }

  Future<void> _submitSignUp() async {
    final name = _signUpNameCtrl.text.trim();
    final email = _signUpEmailCtrl.text.trim();
    final pass = _signUpPassCtrl.text;
    final confirm = _signUpConfirmCtrl.text;

    if (name.length < 2) {
      setState(() => _localValidationError = 'Please enter your full name.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _localValidationError = 'Please enter a valid email address.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _localValidationError = 'Password must be at least 6 characters.');
      return;
    }
    if (pass != confirm) {
      setState(() => _localValidationError = 'Passwords do not match.');
      return;
    }
    if (!_agreeTerms) {
      setState(() => _localValidationError = 'Please agree to the Terms & Privacy Policy.');
      return;
    }
    setState(() => _localValidationError = null);

    final username = email.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final ok = await ref.read(authProvider.notifier).register(
          email: email,
          password: pass,
          username: username.length >= 3 ? username : '${username}_oss',
          displayName: name,
        );
    if (ok && mounted) {
      await ref.read(memberCardProvider.notifier).ensureCard(name: name, isGuest: false);
      await ref.read(catalogProvider.notifier).syncUserCloudData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created! Welcome to KadakStore OSS.')),
        );
      }
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetCtrl = TextEditingController(text: _signInEmailCtrl.text.trim());
    try {
      await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter your registered email to receive a password reset link.'),
            const SizedBox(height: 12),
            TextField(
              controller: resetCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final email = resetCtrl.text.trim();
              if (email.isEmpty || !email.contains('@')) return;
              Navigator.pop(ctx);
              final err = await ref.read(authProvider.notifier).sendPasswordReset(email);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(err ?? 'Password reset link sent to $email.'),
                  ),
                );
              }
            },
            child: const Text('Send Link'),
          ),
        ],
        ),
      );
    } finally {
      resetCtrl.dispose();
    }
  }

  void _showTermsSheet() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terms & Privacy Policy'),
        content: const Text(
          'KadakStore OSS is open-source (MIT License). Your email and cloud sync items (favorites, collections, theme studio settings, and app reviews) are stored securely in Firebase Authentication & Cloud Firestore solely to sync across your devices. Zero ads, zero tracking, zero telemetry.',
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Granular: catalog churn (feed refresh etc.) must not rebuild the
    // auth form; only the signed-in hub needs favorites/collections.
    final auth = ref.watch(
      authProvider.select((a) => (user: a.user, loading: a.loading, error: a.error)),
    );
    final tokens = context.tokens;

    if (auth.user != null) {
      final allKnownApps = ref.watch(catalogProvider.select((c) => c.allKnownApps));
      final favoriteIds = ref.watch(catalogProvider.select((c) => c.favoriteIds));
      final collections = ref.watch(catalogProvider.select((c) => c.collections));
      return _buildSignedInHub(
        context,
        user: auth.user!,
        allKnownApps: allKnownApps,
        favoriteIds: favoriteIds,
        collections: collections,
        tokens: tokens,
      );
    }

    final disableMotion = KadakMotion.isReducedMotion(context);
    // Spec palette: main action lime (tokens.primary), alag gold nahi.
    final goldPrimary = tokens.primary;
    final goldDeep = tokens.primary;

    return Scaffold(
      backgroundColor: tokens.bgBottom,
      body: Stack(
        children: [
          // Flowing Silk Ribbon Backdrop (Login V7)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _ribbonCtrl,
              builder: (_, _) => CustomPaint(
                painter: _SilkRibbonPainter(
                  phase: disableMotion ? 0.2 : _ribbonCtrl.value * 2 * math.pi,
                  gold: goldPrimary,
                  accent: tokens.secondary,
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => context.canPop() ? context.pop() : context.go('/discover'),
                        icon: Icon(Icons.arrow_back_rounded, color: context.tokens.textPrimary),
                      ),
                      TextButton(
                        onPressed: () async {
                          final existing = ref.read(memberCardProvider);
                          if (existing == null) {
                            final name = await askGuestCardName(context);
                            if (!context.mounted) return;
                            await ref.read(memberCardProvider.notifier).ensureCard(
                                  name: (name == null || name.isEmpty) ? 'Guest' : name,
                                  isGuest: true,
                                );
                          }
                          if (context.mounted) context.go('/discover');
                        },
                        child: Text(
                          'Continue as Guest',
                          style: TextStyle(color: goldPrimary.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final media = MediaQuery.of(context);
                      final isLandscape = constraints.maxWidth > constraints.maxHeight;
                      // Landscape/keyboard: narrower form, tighter
                      // padding, bottom inset so fields scroll clear
                      // of the keyboard instead of overflowing.
                      return Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            18,
                            isLandscape ? 2 : 6,
                            18,
                            24 + media.viewInsets.bottom,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isLandscape ? 520 : 440,
                            ),
                        child: AnimatedBuilder(
                          animation: _flipCtrl,
                          builder: (context, _) {
                            final t = disableMotion ? (_isSignUp ? 1.0 : 0.0) : _flipCtrl.value;
                            final angle = t * math.pi;
                            final showBack = angle > math.pi / 2;
                            final inTransition = !disableMotion && (t > 0.34 && t < 0.66);

                            return Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0011)
                                ..rotateY(angle),
                              child: Transform(
                                alignment: Alignment.center,
                                transform: showBack ? Matrix4.rotationY(math.pi) : Matrix4.identity(),
                                child: _OctagonalGlassCard(
                                  borderColor: goldPrimary.withValues(alpha: 0.30),
                                  child: inTransition
                                      ? _buildMidFlipShield(goldPrimary)
                                      : (showBack
                                          ? _buildCreateAccountForm(auth, goldPrimary, goldDeep)
                                          : _buildWelcomeBackForm(auth, goldPrimary, goldDeep)),
                                ),
                              ),
                            );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMidFlipShield(Color gold) {
    final viewportHeight = MediaQuery.sizeOf(context).height;
    return SizedBox(
      height: viewportHeight < 500 ? viewportHeight * 0.55 : 360,
      child: Center(
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: context.tokens.surfaceAlt,
            border: Border.all(color: gold.withValues(alpha: 0.40), width: 1.3),
            boxShadow: [
              BoxShadow(
                color: gold.withValues(alpha: 0.15),
                blurRadius: 24,
              ),
            ],
          ),
          child: Icon(Icons.bolt_rounded, size: 38, color: gold),
        ),
      ),
    );
  }

  Widget _buildWelcomeBackForm(({StoreUser? user, bool loading, String? error}) auth, Color gold, Color goldDeep) {
    final errorMsg = _localValidationError ?? auth.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Welcome Back',
          style: TextStyle(
            color: context.tokens.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Sign in to your secure KadakStore OSS account',
          style: TextStyle(color: context.tokens.textSecondary, fontSize: 13.5),
        ),
        const SizedBox(height: 24),

        _V7FieldLabel('Email Address'),
        const SizedBox(height: 6),
        _V7Input(
          controller: _signInEmailCtrl,
          hint: 'name@domain.com',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          accent: gold,
        ),
        const SizedBox(height: 16),

        _V7FieldLabel('Password'),
        const SizedBox(height: 6),
        _V7Input(
          controller: _signInPassCtrl,
          hint: '••••••••••••',
          icon: Icons.lock_outline_rounded,
          obscure: _obscureSignIn,
          accent: gold,
          suffix: IconButton(
            onPressed: () => setState(() => _obscureSignIn = !_obscureSignIn),
            icon: Icon(
              _obscureSignIn ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: context.tokens.textSecondary,
              size: 20,
            ),
          ),
        ),
        const SizedBox(height: 12),

        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            GestureDetector(
              onTap: () => setState(() => _rememberMe = !_rememberMe),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _rememberMe,
                      activeColor: gold,
                      checkColor: context.tokens.bgTop,
                      side: BorderSide(color: context.tokens.border),
                      onChanged: (v) => setState(() => _rememberMe = v ?? true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Remember me', style: TextStyle(color: context.tokens.textSecondary, fontSize: 12.5)),
                ],
              ),
            ),
            GestureDetector(
              onTap: _showForgotPasswordDialog,
              child: Text(
                'Forgot password?',
                style: TextStyle(color: gold, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),

        if (errorMsg != null) ...[
          const SizedBox(height: 12),
          _V7ErrorBanner(message: errorMsg),
        ],

        const SizedBox(height: 20),
        _GoldGradientButton(
          label: 'Sign In',
          loading: auth.loading,
          gold: gold,
          goldDeep: goldDeep,
          onPressed: _submitSignIn,
        ),

        const SizedBox(height: 18),
        _V7Divider(),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: _ProviderButton(
                label: 'Google',
                icon: Icons.g_mobiledata_rounded,
                onTap: auth.loading
                    ? null
                    : () async {
                        final ok = await ref.read(authProvider.notifier).signInWithGoogle();
                        if (ok && mounted) await ref.read(catalogProvider.notifier).syncUserCloudData();
                      },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ProviderButton(
                label: 'GitHub',
                icon: Icons.code_rounded,
                onTap: auth.loading
                    ? null
                    : () async {
                        final ok = await ref.read(authProvider.notifier).signInWithGithub();
                        if (ok && mounted) await ref.read(catalogProvider.notifier).syncUserCloudData();
                      },
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              "Don't have an account? ",
              style: TextStyle(color: context.tokens.textSecondary, fontSize: 13),
            ),
            GestureDetector(
              onTap: () => _toggleMode(true),
              child: Text(
                'Sign up',
                style: TextStyle(color: gold, fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCreateAccountForm(({StoreUser? user, bool loading, String? error}) auth, Color gold, Color goldDeep) {
    final errorMsg = _localValidationError ?? auth.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Create Account',
          style: TextStyle(
            color: context.tokens.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Join us today and set up your cloud-synced store',
          style: TextStyle(color: context.tokens.textSecondary, fontSize: 13.5),
        ),
        const SizedBox(height: 20),

        _V7FieldLabel('Full Name'),
        const SizedBox(height: 6),
        _V7Input(
          controller: _signUpNameCtrl,
          hint: 'Your Name',
          icon: Icons.person_outline_rounded,
          accent: gold,
        ),
        const SizedBox(height: 14),

        _V7FieldLabel('Email Address'),
        const SizedBox(height: 6),
        _V7Input(
          controller: _signUpEmailCtrl,
          hint: 'name@domain.com',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          accent: gold,
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _V7FieldLabel('Password'),
                  const SizedBox(height: 6),
                  _V7Input(
                    controller: _signUpPassCtrl,
                    hint: 'Min 6 chars',
                    icon: Icons.lock_outline_rounded,
                    obscure: _obscureSignUp,
                    accent: gold,
                    suffix: IconButton(
                      onPressed: () => setState(() => _obscureSignUp = !_obscureSignUp),
                      icon: Icon(
                        _obscureSignUp ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: context.tokens.textSecondary,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _V7FieldLabel('Confirm'),
                  const SizedBox(height: 6),
                  _V7Input(
                    controller: _signUpConfirmCtrl,
                    hint: 'Repeat',
                    icon: Icons.verified_user_outlined,
                    obscure: _obscureSignUp,
                    accent: gold,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                value: _agreeTerms,
                activeColor: gold,
                checkColor: context.tokens.bgTop,
                side: BorderSide(color: context.tokens.border),
                onChanged: (v) => setState(() => _agreeTerms = v ?? false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: _showTermsSheet,
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(color: context.tokens.textSecondary, fontSize: 12),
                    children: [
                      const TextSpan(text: 'I agree to the '),
                      TextSpan(
                        text: 'Terms & Privacy Policy',
                        style: TextStyle(color: gold, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        if (errorMsg != null) ...[
          const SizedBox(height: 10),
          _V7ErrorBanner(message: errorMsg),
        ],

        const SizedBox(height: 18),
        _GoldGradientButton(
          label: 'Create Account',
          loading: auth.loading,
          gold: gold,
          goldDeep: goldDeep,
          onPressed: _submitSignUp,
        ),

        const SizedBox(height: 16),
        _V7Divider(),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: _ProviderButton(
                label: 'Google',
                icon: Icons.g_mobiledata_rounded,
                onTap: auth.loading
                    ? null
                    : () async {
                        final ok = await ref.read(authProvider.notifier).signInWithGoogle();
                        if (ok && mounted) await ref.read(catalogProvider.notifier).syncUserCloudData();
                      },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ProviderButton(
                label: 'GitHub',
                icon: Icons.code_rounded,
                onTap: auth.loading
                    ? null
                    : () async {
                        final ok = await ref.read(authProvider.notifier).signInWithGithub();
                        if (ok && mounted) await ref.read(catalogProvider.notifier).syncUserCloudData();
                      },
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Already have an account? ',
              style: TextStyle(color: context.tokens.textSecondary, fontSize: 13),
            ),
            GestureDetector(
              onTap: () => _toggleMode(false),
              child: Text(
                'Sign in',
                style: TextStyle(color: gold, fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSignedInHub(
    BuildContext context, {
    required StoreUser user,
    required List<StoreApp> allKnownApps,
    required Set<String> favoriteIds,
    required List<UserCollection> collections,
    required KadakDesignTokens tokens,
  }) {
    final favoriteApps = allKnownApps.where((a) => favoriteIds.contains(a.id)).toList();
    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Account & Cloud Sync')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: tokens.secondary.withValues(alpha: 0.18),
                  backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
                  child: user.avatarUrl == null ? Icon(Icons.person, color: tokens.secondary) : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user.displayName,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (user.isAdmin) ...[
                            const SizedBox(width: 8),
                            const Chip(label: Text('ADMIN'), visualDensity: VisualDensity.compact),
                          ],
                        ],
                      ),
                      Text(
                        '@${user.username} • ${user.email ?? 'Firebase Synced'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sign Out',
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                  icon: Icon(Icons.logout_rounded, color: tokens.danger),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            onTap: () async {
              await ref.read(authProvider.notifier).syncThemeToCloud(ref.read(settingsProvider).theme);
              await ref.read(catalogProvider.notifier).syncUserCloudData();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Theme, bookmarks & collections synced to cloud!')),
                );
              }
            },
            child: Row(
              children: [
                Icon(Icons.cloud_done_rounded, color: tokens.success),
                const SizedBox(width: 12),
                const Expanded(child: Text('Sync Preferences & Bookmarks Now')),
                const Icon(Icons.sync_rounded),
              ],
            ),
          ),

          if (user.isAdmin) ...[
            const SizedBox(height: 12),
            KadakSurface(
              padding: const EdgeInsets.all(14),
              borderColor: tokens.primary.withValues(alpha: 0.5),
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

          if (collections.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Cloud Collections', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ...collections.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KadakSurface(
                    padding: const EdgeInsets.all(12),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.folder_special_rounded, color: tokens.textSecondary),
                      title: Text(c.name),
                      subtitle: Text('${c.appIds.length} saved apps'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => ref.read(catalogProvider.notifier).deleteUserCollection(c.id),
                      ),
                    ),
                  ),
                )),
          ],

          const SizedBox(height: 20),
          Text('Saved Bookmarks (${favoriteApps.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (favoriteApps.isEmpty)
            KadakSurface(
              padding: const EdgeInsets.all(16),
              child: Text('Bookmark any app to access it here and sync across your devices.',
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
        ),
      ),
    );
  }
}

class _OctagonCardClipper extends CustomClipper<Path> {
  final double cut;
  const _OctagonCardClipper({this.cut = 28});

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(cut, 0)
      ..lineTo(w - cut, 0)
      ..lineTo(w, cut)
      ..lineTo(w, h - cut)
      ..lineTo(w - cut, h)
      ..lineTo(cut, h)
      ..lineTo(0, h - cut)
      ..lineTo(0, cut)
      ..close();
  }

  @override
  bool shouldReclip(covariant _OctagonCardClipper oldClipper) => oldClipper.cut != cut;
}

class _OctagonBorderPainter extends CustomPainter {
  final double cut;
  final Color color;
  const _OctagonBorderPainter({required this.cut, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = _OctagonCardClipper(cut: cut).getClip(size);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color,
          color.withValues(alpha: 0.25),
          color.withValues(alpha: 0.5),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _OctagonBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cut != cut;
}

class _OctagonalGlassCard extends StatelessWidget {
  final Widget child;
  final Color borderColor;

  const _OctagonalGlassCard({required this.child, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    const cut = 26.0;
    return CustomPaint(
      foregroundPainter: _OctagonBorderPainter(cut: cut, color: borderColor),
      child: ClipPath(
        clipper: const _OctagonCardClipper(cut: cut),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  context.tokens.surface.withValues(alpha: 0.92),
                  context.tokens.bgBottom.withValues(alpha: 0.95),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _SilkRibbonPainter extends CustomPainter {
  final double phase;
  final Color gold;
  final Color accent;

  const _SilkRibbonPainter({required this.phase, required this.gold, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.1),
        radius: 0.85,
        colors: [
          gold.withValues(alpha: 0.08),
          accent.withValues(alpha: 0.05),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glow);

    for (var i = 0; i < 3; i++) {
      final dy = math.sin(phase + i * 1.1) * 18;
      final path = Path()
        ..moveTo(-40, h * (0.34 + i * 0.12) + dy)
        ..cubicTo(
          w * 0.28,
          h * (0.18 + i * 0.09) - dy,
          w * 0.68,
          h * (0.62 - i * 0.08) + dy,
          w + 40,
          h * (0.38 + i * 0.1) - dy,
        );
      final ribbonPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (28 - i * 6).toDouble()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            gold.withValues(alpha: 0.14 - i * 0.03),
            accent.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(Offset.zero & size);
      canvas.drawPath(path, ribbonPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SilkRibbonPainter oldDelegate) => oldDelegate.phase != phase;
}

class _V7FieldLabel extends StatelessWidget {
  final String text;
  const _V7FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: context.tokens.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _V7Input extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final Color accent;
  final Widget? suffix;

  const _V7Input({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    required this.accent,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: TextStyle(color: context.tokens.textPrimary, fontSize: 14),
      cursorColor: accent,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: context.tokens.textSecondary, fontSize: 13.5),
        prefixIcon: Icon(icon, color: context.tokens.textSecondary, size: 19),
        suffixIcon: suffix,
        filled: true,
        fillColor: context.tokens.surfaceAlt.withValues(alpha: 0.6),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
    );
  }
}

class _GoldGradientButton extends StatelessWidget {
  final String label;
  final bool loading;
  final Color gold;
  final Color goldDeep;
  final VoidCallback onPressed;

  const _GoldGradientButton({
    required this.label,
    required this.loading,
    required this.gold,
    required this.goldDeep,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [gold, goldDeep]),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: gold.withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: loading ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: context.tokens.bgTop),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            color: context.tokens.bgTop,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 18, color: context.tokens.bgTop),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _V7Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: context.tokens.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'or continue with',
            style: TextStyle(color: context.tokens.textSecondary, fontSize: 12),
          ),
        ),
        Expanded(child: Divider(color: context.tokens.border)),
      ],
    );
  }
}

class _ProviderButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  const _ProviderButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: context.tokens.textPrimary,
        backgroundColor: context.tokens.surfaceAlt.withValues(alpha: 0.5),
        side: BorderSide(color: context.tokens.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _V7ErrorBanner extends StatelessWidget {
  final String message;
  const _V7ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    final needsConsole = message.contains('Firebase Console') || message.contains('audiogatha');
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.tokens.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.tokens.danger.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: TextStyle(color: context.tokens.danger, fontSize: 12.5)),
          if (needsConsole) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: context.tokens.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => launchUrl(
                Uri.parse('https://console.firebase.google.com/project/audiogatha/authentication/providers'),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: const Text('Open Firebase Console', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }
}
