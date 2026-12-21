import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../cloudflare_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/watch_widgets.dart';
import 'record_form_page.dart';

class RecordsPage extends StatefulWidget {
  const RecordsPage({super.key, required this.api, required this.zone});

  final CloudflareApi api;
  final CfZone zone;

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  final _searchController = TextEditingController();
  final Set<String> _busyRecordIds = <String>{};
  List<DnsRecord> _records = const [];
  String _typeFilter = '全部';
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
      final records = await widget.api.listDnsRecords(widget.zone.id);
      records.sort((a, b) {
        final type = a.type.compareTo(b.type);
        return type != 0 ? type : a.name.compareTo(b.name);
      });
      if (!mounted) return;
      setState(() {
        _records = records;
        _loading = false;
        if (_typeFilter != '全部' &&
            !records.any((item) => item.type == _typeFilter)) {
          _typeFilter = '全部';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  List<String> get _types {
    final present = _records.map((record) => record.type).toSet();
    final ordered = <String>['全部'];
    for (final type in commonRecordTypes) {
      if (present.contains(type)) ordered.add(type);
    }
    final extras =
        present.where((type) => !commonRecordTypes.contains(type)).toList()
          ..sort();
    ordered.addAll(extras);
    return ordered;
  }

  List<DnsRecord> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    return _records.where((record) {
      if (_typeFilter != '全部' && record.type != _typeFilter) return false;
      if (query.isEmpty) return true;
      return record.name.toLowerCase().contains(query) ||
          record.displayContent.toLowerCase().contains(query) ||
          (record.comment ?? '').toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _copyRecordName(DnsRecord record) async {
    await Clipboard.setData(ClipboardData(text: record.name));
    if (mounted) showWatchMessage(context, '已复制记录域名');
  }

  Future<void> _openForm([DnsRecord? record]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            RecordFormPage(api: widget.api, zone: widget.zone, record: record),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _toggleProxied(DnsRecord record) async {
    if (_busyRecordIds.contains(record.id)) return;
    setState(() => _busyRecordIds.add(record.id));
    try {
      final updated = await widget.api.setProxied(
        widget.zone.id,
        record.id,
        !record.proxied,
      );
      if (!mounted) return;
      setState(() {
        _records = _records
            .map((item) => item.id == record.id ? updated : item)
            .toList();
      });
      showWatchMessage(context, updated.proxied ? '已开启小黄云代理' : '已关闭代理，仅 DNS');
    } catch (error) {
      if (mounted) showWatchMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busyRecordIds.remove(record.id));
    }
  }

  Future<void> _delete(DnsRecord record) async {
    final confirmed = await confirmWatchAction(
      context,
      title: '删除这条记录？',
      message:
          '${record.type}  ${shortRecordName(record.name, widget.zone.name)}\n${record.displayContent}',
      confirmLabel: '删除',
    );
    if (!confirmed || _busyRecordIds.contains(record.id)) return;
    setState(() => _busyRecordIds.add(record.id));
    try {
      await widget.api.deleteDnsRecord(widget.zone.id, record.id);
      if (!mounted) return;
      setState(
        () =>
            _records = _records.where((item) => item.id != record.id).toList(),
      );
      showWatchMessage(context, '记录已删除');
    } catch (error) {
      if (mounted) showWatchMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busyRecordIds.remove(record.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = _filtered;
    final compact = MediaQuery.sizeOf(context).width < 320;
    return WatchScaffold(
      title: widget.zone.name,
      subtitle: _loading ? '读取 DNS 记录中' : '${_records.length} 条 DNS 记录',
      actions: [
        WatchIconButton(
          icon: Icons.refresh_rounded,
          tooltip: '刷新',
          onPressed: _loading ? null : _load,
        ),
      ],
      bottom: WatchButton(
        label: '添加 DNS 记录',
        icon: Icons.add_rounded,
        onPressed: _loading ? null : () => _openForm(),
      ),
      child: RefreshIndicator(
        color: WatchColors.yellow,
        backgroundColor: WatchColors.surfaceBright,
        onRefresh: _load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount:
              1 +
              (_loading || _error != null || records.isEmpty
                  ? 1
                  : records.length),
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    style: TextStyle(
                      fontSize: compact ? 15.5 : 17.5,
                      fontWeight: FontWeight.w700,
                      color: WatchColors.text,
                    ),
                    decoration: InputDecoration(
                      hintText: compact ? '搜索名称 / 内容' : '搜索名称 / 内容 / 备注',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: compact ? 21 : 24,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: compact ? 10 : 16,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 7 : 11),
                  SizedBox(
                    height: compact ? 34 : 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _types.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final type = _types[index];
                        return _TypeChip(
                          label: type,
                          selected: type == _typeFilter,
                          onTap: () => setState(() => _typeFilter = type),
                        );
                      },
                    ),
                  ),
                ],
              );
            }

            if (_loading) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (_error != null) {
              return StateMessage(
                icon: Icons.cloud_off_rounded,
                title: '读取失败',
                message: _error,
                action: WatchButton(label: '重试', onPressed: _load),
              );
            }
            if (records.isEmpty) {
              return StateMessage(
                icon: Icons.dns_rounded,
                title: _records.isEmpty ? '还没有 DNS 记录' : '没有匹配记录',
                message: _records.isEmpty ? '点击下方按钮添加第一条记录' : '换个关键词或类型筛选',
              );
            }

            final record = records[index - 1];
            return _RecordCard(
              record: record,
              zoneName: widget.zone.name,
              busy: _busyRecordIds.contains(record.id),
              onTap: () => _openForm(record),
              onLongPress: () => _copyRecordName(record),
              onDelete: () => _delete(record),
              onToggleProxied: record.proxiable
                  ? () => _toggleProxied(record)
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 320;
    return Material(
      color: selected ? WatchColors.yellow : WatchColors.surfaceBright,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minWidth: compact ? 50 : 58),
          padding: EdgeInsets.symmetric(horizontal: compact ? 11 : 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? WatchColors.yellow : WatchColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFF201200) : WatchColors.text,
              fontSize: compact ? 13.5 : 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.zoneName,
    required this.busy,
    required this.onTap,
    required this.onLongPress,
    required this.onDelete,
    this.onToggleProxied,
  });

  final DnsRecord record;
  final String zoneName;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onDelete;
  final VoidCallback? onToggleProxied;

  @override
  Widget build(BuildContext context) {
    final shortName = shortRecordName(record.name, zoneName);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: busy ? 0.55 : 1,
      child: WatchCard(
        onTap: busy ? null : onTap,
        onLongPress: busy ? null : onLongPress,
        padding: const EdgeInsets.all(13),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 300;
            final proxyControl = onToggleProxied != null
                ? _SmallAction(
                    tooltip: record.proxied ? '关闭代理' : '开启代理',
                    icon: record.proxied
                        ? Icons.cloud_rounded
                        : Icons.cloud_off_rounded,
                    color: record.proxied
                        ? WatchColors.yellow
                        : WatchColors.muted,
                    onPressed: busy ? null : onToggleProxied,
                  )
                : const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.public_off_rounded,
                      color: Color(0xFF75694F),
                      size: 19,
                    ),
                  );
            final deleteControl = _SmallAction(
              tooltip: '删除',
              icon: Icons.delete_outline_rounded,
              color: WatchColors.danger,
              onPressed: busy ? null : onDelete,
            );
            final title = Expanded(
              child: Text(
                shortName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            );
            final content = Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                record.displayContent,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(fontSize: 16.5),
              ),
            );
            final meta = Wrap(
              spacing: 8,
              runSpacing: 5,
              children: [
                _MetaText('TTL ${ttlLabel(record.ttl)}'),
                if (record.priority != null)
                  _MetaText('优先级 ${record.priority}'),
                if ((record.comment ?? '').isNotEmpty)
                  _MetaText('备注 ${record.comment}'),
              ],
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TypeBadge(record.type),
                      const SizedBox(width: 10),
                      title,
                    ],
                  ),
                  content,
                  const SizedBox(height: 7),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: meta),
                      proxyControl,
                      const SizedBox(width: 5),
                      deleteControl,
                    ],
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TypeBadge(record.type),
                    const SizedBox(width: 10),
                    title,
                    proxyControl,
                    const SizedBox(width: 5),
                    deleteControl,
                  ],
                ),
                content,
                const SizedBox(height: 7),
                meta,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: WatchColors.surfaceBright,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: color, size: 23),
          ),
        ),
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13.5),
    );
  }
}
