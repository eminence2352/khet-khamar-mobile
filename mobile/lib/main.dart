import 'core/widgets/app_motion.dart';
import 'features/messages/providers/messages_provider.dart';
import 'features/messages/screens/chat_screen.dart';

import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/glass_surface.dart';

import 'core/config/api_config.dart';
import 'features/settings/screens/server_screen.dart';
import 'features/community/providers/notifications_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/storage/token_storage.dart';
import 'core/providers/app_providers.dart';
import 'core/utils/jwt_utils.dart';
import 'core/network/http_client.dart';
import 'features/feed/screens/feed_screen.dart';
import 'features/marketplace/screens/marketplace_screen.dart';
import 'features/weather/screens/weather_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/auth/screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  {
    try {
      ApiConfig.localServerUrl = await TokenStorage.getServerUrl();
    } catch (_) {
      /* AuthGate reports storage/session errors. */
    }
  }
  runApp(const ProviderScope(child: KhetKhamarApp()));
}

class KhetKhamarApp extends StatelessWidget {
  const KhetKhamarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Khet-Khamar',
      navigatorObservers: [appRouteObserver],
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      builder: (context, child) =>
          AppBackdrop(child: child ?? const SizedBox()),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  String? _sessionError;
  Future<void> _checkSession() async {
    if (mounted) setState(() => _sessionError = null);
    try {
      final refreshToken = await TokenStorage.getRefreshToken();
      if (!mounted) return;
      if (refreshToken == null) {
        _goToLogin();
        return;
      }
      final newAccessToken = await ref
          .read(authApiProvider)
          .refresh(refreshToken);
      await TokenStorage.saveAccessToken(newAccessToken);
      if (!mounted) return;
      ref.read(apiClientProvider).setAccessToken(newAccessToken);
      ref.read(currentUserRoleProvider.notifier).state = decodeRoleFromToken(
        newAccessToken,
      );
      _goToNavShell();
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await TokenStorage.clear();
        _goToLogin();
      } else if (mounted) {
        setState(() => _sessionError = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _sessionError = 'Could not restore your session. Please retry.',
        );
      }
    }
  }

  void _goToLogin() {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  void _goToNavShell() {
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const NavShell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _sessionError == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Unable to connect',
                      style: TextStyle(fontSize: 20),
                    ),
                    const SizedBox(height: 12),
                    Text(_sessionError!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _checkSession,
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ServerScreen()),
                      ),
                      child: const Text('Server connection'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await TokenStorage.clear();
                        _goToLogin();
                      },
                      child: const Text('Use another account'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class NavShell extends ConsumerStatefulWidget {
  const NavShell({super.key});

  @override
  ConsumerState<NavShell> createState() => _NavShellState();
}

class _NavShellState extends ConsumerState<NavShell> {
  int _selectedIndex = 0;
  int _lastAlertId = 0;
  final _visited = <int>{0};

  static const List<Widget> _screens = [
    FeedScreen(),
    MarketplaceScreen(),
    WeatherScreen(),
    ProfileScreen(),
  ];

  void _onTap(int index) {
    setState(() {
      _selectedIndex = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep lifecycle polling alive without rebuilding every tab on each poll.
    ref.listen(notificationsProvider, (_, _) {});
    ref.listen(messagesProvider, (previous, next) {
      final latest = next.latest;
      if (latest == null) return;
      final id = (latest['id'] as num).toInt();
      final alreadyInitialized = previous?.initialized == true;
      if (id <= _lastAlertId) return;
      _lastAlertId = id;
      if (!alreadyInitialized ||
          activeConversation.value ==
              conversationKey(latest['sender_id'], latest['thread_id'])) {
        return;
      }
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              const Icon(Icons.chat_bubble_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${latest['name']}: ${latest['content']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Open',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  userId: latest['sender_id'],
                  name: latest['name'],
                  threadId: latest['thread_id'],
                ),
              ),
            ),
          ),
        ),
      );
    });
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          for (var i = 0; i < _screens.length; i++)
            _visited.contains(i) ? _screens[i] : const SizedBox(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: GlassSurface(
          frosted: true,
          padding: const EdgeInsets.all(4),
          borderRadius: BorderRadius.circular(36),
          child: LiquidNavigation(selected: _selectedIndex, onChanged: _onTap),
        ),
      ),
    );
  }
}
