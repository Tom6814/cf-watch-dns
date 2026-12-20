import 'package:material_ui/material_ui.dart';

import 'cloudflare_api.dart';
import 'pages/token_page.dart';
import 'pages/zones_page.dart';
import 'theme.dart';
import 'token_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CfWatchDnsApp());
}

class CfWatchDnsApp extends StatefulWidget {
  const CfWatchDnsApp({super.key});

  @override
  State<CfWatchDnsApp> createState() => _CfWatchDnsAppState();
}

class _CfWatchDnsAppState extends State<CfWatchDnsApp> {
  final _tokenStore = TokenStore();
  bool _restoring = true;
  String? _token;
  CloudflareApi? _api;

  @override
  void initState() {
    super.initState();
    _restoreToken();
  }

  Future<void> _restoreToken() async {
    try {
      final token = await _tokenStore.read();
      if (!mounted) return;
      setState(() {
        _replaceToken(
          token == null || token.trim().isEmpty ? null : token.trim(),
        );
        _restoring = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _replaceToken(null);
        _restoring = false;
      });
    }
  }

  Future<void> _acceptToken(String token) async {
    await _tokenStore.save(token);
    if (!mounted) return;
    setState(() => _replaceToken(token.trim()));
  }

  Future<void> _signOut() async {
    await _tokenStore.clear();
    if (!mounted) return;
    setState(() => _replaceToken(null));
  }

  void _replaceToken(String? token) {
    if (_token == token && (_api != null) == (token != null)) return;
    _api?.close();
    _token = token;
    _api = token == null ? null : CloudflareApi(token);
  }

  @override
  void dispose() {
    _api?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CF Watch DNS',
      debugShowCheckedModeBanner: false,
      theme: buildWatchTheme(),
      home: _restoring
          ? const _BootPage()
          : _token == null
          ? TokenPage(onTokenAccepted: _acceptToken)
          : ZonesPage(key: ValueKey(_token), api: _api!, onSignOut: _signOut),
    );
  }
}

class _BootPage extends StatelessWidget {
  const _BootPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [WatchColors.yellow, WatchColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(
                Icons.cloud_rounded,
                size: 39,
                color: Color(0xFF201200),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'CF Watch DNS',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 18),
            const SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(strokeWidth: 4),
            ),
          ],
        ),
      ),
    );
  }
}
