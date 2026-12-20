import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../cloudflare_api.dart';
import '../theme.dart';
import '../widgets/watch_widgets.dart';

class TokenPage extends StatefulWidget {
  const TokenPage({super.key, required this.onTokenAccepted});

  final ValueChanged<String> onTokenAccepted;

  @override
  State<TokenPage> createState() => _TokenPageState();
}

class _TokenPageState extends State<TokenPage> {
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      showWatchMessage(context, '剪贴板里没有 Token', error: true);
      return;
    }
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _error = null);
  }

  Future<void> _verify() async {
    final token = _controller.text.trim();
    if (token.length < 20) {
      setState(() => _error = '请粘贴完整 Cloudflare API Token');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = CloudflareApi(token);
    try {
      await api.verifyToken();
      await api.verifyZoneReadAccess();
      if (!mounted) return;
      widget.onTokenAccepted(token);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      api.close();
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WatchScaffold(
      title: 'Cloudflare DNS',
      subtitle: '手表端轻量管理',
      showBack: false,
      bottom: WatchButton(
        label: '验证并进入',
        icon: Icons.login_rounded,
        loading: _loading,
        onPressed: _loading ? null : _verify,
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            Center(
              child: Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [WatchColors.yellow, WatchColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: WatchColors.primary.withValues(alpha: 0.25),
                      blurRadius: 26,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.cloud_rounded,
                  size: 41,
                  color: Color(0xFF201200),
                ),
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _controller,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: WatchColors.text,
              ),
              decoration: InputDecoration(
                labelText: 'API Token',
                hintText: '粘贴 Cloudflare Token',
                errorText: _error,
                suffixIcon: IconButton(
                  tooltip: _obscure ? '显示' : '隐藏',
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 12),
            WatchButton(
              label: '粘贴 Token',
              icon: Icons.content_paste_rounded,
              kind: WatchButtonKind.secondary,
              onPressed: _loading ? null : _paste,
            ),
            const SizedBox(height: 12),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  color: WatchColors.yellow,
                  size: 23,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '需 Zone Read + DNS Read/Edit；仅存本机。',
                    style: TextStyle(
                      color: WatchColors.muted,
                      fontSize: 13.5,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
