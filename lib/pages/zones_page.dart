import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../cloudflare_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/watch_widgets.dart';
import 'records_page.dart';

class ZonesPage extends StatefulWidget {
  const ZonesPage({super.key, required this.api, required this.onSignOut});

  final CloudflareApi api;
  final VoidCallback onSignOut;

  @override
  State<ZonesPage> createState() => _ZonesPageState();
}

class _ZonesPageState extends State<ZonesPage> {
  final _searchController = TextEditingController();
  List<CfZone> _zones = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final zones = await widget.api.listZones();
      zones.sort((a, b) => a.name.compareTo(b.name));
      if (!mounted) return;
      setState(() {
        _zones = zones;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  List<CfZone> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _zones;
    return _zones
        .where((zone) => zone.name.toLowerCase().contains(query))
        .toList();
  }

  Future<void> _copyZoneName(CfZone zone) async {
    await Clipboard.setData(ClipboardData(text: zone.name));
    if (mounted) showWatchMessage(context, '已复制域名');
  }

  Future<void> _signOut() async {
    final confirmed = await confirmWatchAction(
      context,
      title: '清除 Token？',
      message: '只会删除手表本机保存的 Token，Cloudflare 后台不受影响。',
      confirmLabel: '清除',
      icon: Icons.logout_rounded,
    );
    if (confirmed) widget.onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final zones = _filtered;
    final compact = MediaQuery.sizeOf(context).width < 320;
    return WatchScaffold(
      title: '选择域名',
      subtitle: _loading ? '正在读取 Cloudflare' : '${_zones.length} 个域名',
      showBack: false,
      actions: [
        WatchIconButton(
          icon: Icons.refresh_rounded,
          tooltip: '刷新',
          onPressed: _loading ? null : _load,
        ),
        const SizedBox(width: 8),
        WatchIconButton(
          icon: Icons.logout_rounded,
          tooltip: '清除 Token',
          color: WatchColors.danger,
          onPressed: _signOut,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            style: TextStyle(
              fontSize: compact ? 15.5 : 18,
              fontWeight: FontWeight.w700,
              color: WatchColors.text,
            ),
            decoration: InputDecoration(
              hintText: '搜索域名',
              prefixIcon: Icon(Icons.search_rounded, size: compact ? 21 : 25),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: compact ? 10 : 16,
              ),
            ),
          ),
          SizedBox(height: compact ? 9 : 14),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? StateMessage(
                    icon: Icons.cloud_off_rounded,
                    title: '读取失败',
                    message: _error,
                    action: WatchButton(label: '重试', onPressed: _load),
                  )
                : zones.isEmpty
                ? StateMessage(
                    icon: Icons.domain_disabled_rounded,
                    title: _zones.isEmpty ? '没有可见域名' : '没有匹配结果',
                    message: _zones.isEmpty
                        ? '请确认 Token 有 Zone 读取权限'
                        : '换个关键词试试',
                  )
                : RefreshIndicator(
                    color: WatchColors.yellow,
                    backgroundColor: WatchColors.surfaceBright,
                    onRefresh: _load,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: zones.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 11),
                      itemBuilder: (context, index) {
                        final zone = zones[index];
                        return WatchCard(
                          onLongPress: () => _copyZoneName(zone),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    RecordsPage(api: widget.api, zone: zone),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              Container(
                                width: compact ? 40 : 48,
                                height: compact ? 40 : 48,
                                decoration: BoxDecoration(
                                  color: WatchColors.primary.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(17),
                                ),
                                child: Icon(
                                  Icons.language_rounded,
                                  color: WatchColors.yellow,
                                  size: compact ? 23 : 28,
                                ),
                              ),
                              SizedBox(width: compact ? 9 : 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      zone.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontSize: compact ? 16 : null,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _statusLabel(zone.status),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: WatchColors.yellow,
                                size: compact ? 25 : 31,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    return switch (status) {
      'active' => '已激活',
      'pending' => '等待 NS 生效',
      'moved' => 'NS 已迁移',
      'deactivated' => '已停用',
      '' => '状态未知',
      _ => status,
    };
  }
}
