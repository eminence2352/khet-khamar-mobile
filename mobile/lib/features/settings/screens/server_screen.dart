import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/api_config.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../auth/screens/login_screen.dart';

class ServerScreen extends ConsumerStatefulWidget {
  const ServerScreen({super.key});
  @override
  ConsumerState<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends ConsumerState<ServerScreen> {
  final _address = TextEditingController(
    text: ApiConfig.isLocalHost(Uri.parse(ApiConfig.baseUrl).host)
        ? ApiConfig.baseUrl
        : ApiConfig.laptopBaseUrl,
  );
  bool _busy = false;
  bool _live =
      ApiConfig.liveBaseUrl != null &&
      ApiConfig.baseUrl == ApiConfig.liveBaseUrl;
  @override
  void initState() {
    super.initState();
    if (_live) {
      TokenStorage.getLaptopUrl()
          .then((value) {
            if (mounted && _live && value != null) _address.text = value;
          })
          .catchError((Object _) {});
    }
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final value = (_live ? ApiConfig.liveBaseUrl ?? '' : _address.text.trim())
        .replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.path != '/api' ||
        (uri.scheme == 'http' && !ApiConfig.isLocalHost(uri.host))) {
      showMessage(
        context,
        'Use a local laptop address ending in /api, or an HTTPS server address.',
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await http
          .get(Uri.parse('$value/health'))
          .timeout(const Duration(seconds: 70));
      if (response.statusCode != 200 ||
          jsonDecode(response.body)['status'] != 'ok') {
        throw const FormatException();
      }
      if (!mounted) return;
      // Clear the old session before changing origin; never reuse its tokens.
      ref.read(apiClientProvider).setAccessToken(null);
      ref.read(currentUserRoleProvider.notifier).state = null;
      await TokenStorage.clear();
      if (ApiConfig.isLocalHost(uri.host)) {
        await TokenStorage.saveLaptopUrl(value);
      }
      if (_live && ApiConfig.isLocalHost(Uri.parse(ApiConfig.baseUrl).host)) {
        await TokenStorage.saveLaptopUrl(ApiConfig.baseUrl);
      }
      await TokenStorage.saveServerUrl(value);
      ApiConfig.localServerUrl = value;
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          _live
              ? 'The live server is unavailable. It may be waking up; try again shortly.'
              : 'Could not connect. Check the server address and that your phone and laptop use the same Wi-Fi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Server connection')),
    body: AppContent(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Choose where to connect',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Changing servers signs you out. Accounts and posts are separate on each server.',
          ),
          const SizedBox(height: 24),
          GlassSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<bool>(
                  initialValue: _live,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Connection'),
                  items: [
                    const DropdownMenuItem(
                      value: false,
                      child: Text('Laptop / demo server'),
                    ),
                    DropdownMenuItem(
                      value: true,
                      enabled: ApiConfig.liveBaseUrl != null,
                      child: const Text('Live server'),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _live = value ?? false),
                ),
                const SizedBox(height: 16),
                if (_live)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Use from any internet connection. The free server may take about a minute to wake up.',
                      ),
                      const SizedBox(height: 8),
                      SelectableText(ApiConfig.liveBaseUrl ?? ''),
                    ],
                  )
                else ...[
                  const Text(
                    'For the laptop demo, connect both devices to the same Wi-Fi.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _address,
                    enabled: !_busy,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Server address',
                      hintText: 'http://192.168.0.128:5000/api',
                    ),
                  ),
                ],
                if (ApiConfig.liveBaseUrl == null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'The live server will be available after deployment.',
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _busy ? null : _connect,
                  icon: const Icon(Icons.link),
                  label: Text(_busy ? 'Connecting…' : 'Connect and sign in'),
                ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
