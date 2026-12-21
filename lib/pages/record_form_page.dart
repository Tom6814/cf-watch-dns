import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../cloudflare_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/watch_widgets.dart';

class RecordFormPage extends StatefulWidget {
  const RecordFormPage({
    super.key,
    required this.api,
    required this.zone,
    this.record,
  });

  final CloudflareApi api;
  final CfZone zone;
  final DnsRecord? record;

  @override
  State<RecordFormPage> createState() => _RecordFormPageState();
}

class _RecordFormPageState extends State<RecordFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _contentController;
  late final TextEditingController _priorityController;
  late final TextEditingController _weightController;
  late final TextEditingController _portController;
  late final TextEditingController _targetController;
  late final TextEditingController _flagsController;
  late final TextEditingController _tagController;
  late final TextEditingController _valueController;
  late final TextEditingController _commentController;

  late String _type;
  late int _ttl;
  late bool _proxied;
  bool _saving = false;
  String? _submitError;

  bool get _editing => widget.record != null;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    final data = record?.data;
    final srv = record == null
        ? const SrvValues()
        : parseSrvContent(record.content);
    final caa = record == null
        ? const CaaValues()
        : parseCaaContent(record.content);
    _type = record?.type ?? 'A';
    _ttl = record?.ttl ?? 1;
    _proxied = record?.proxied ?? false;
    _nameController = TextEditingController(
      text: record == null
          ? ''
          : shortRecordName(record.name, widget.zone.name),
    );
    _contentController = TextEditingController(text: record?.content ?? '');
    _priorityController = TextEditingController(
      text: _numberText(data?['priority'] ?? record?.priority ?? srv.priority),
    );
    _weightController = TextEditingController(
      text: _numberText(data?['weight'] ?? srv.weight),
    );
    _portController = TextEditingController(
      text: _numberText(data?['port'] ?? srv.port),
    );
    _targetController = TextEditingController(
      text: data?['target'] as String? ?? srv.target ?? '',
    );
    _flagsController = TextEditingController(
      text: _numberText(data?['flags'] ?? caa.flags),
    );
    _tagController = TextEditingController(
      text: data?['tag'] as String? ?? caa.tag ?? '',
    );
    _valueController = TextEditingController(
      text: data?['value'] as String? ?? caa.value ?? '',
    );
    _commentController = TextEditingController(text: record?.comment ?? '');
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _contentController,
      _priorityController,
      _weightController,
      _portController,
      _targetController,
      _flagsController,
      _tagController,
      _valueController,
      _commentController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _intFrom(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  String _numberText(Object? value) {
    final number = _intFrom(value);
    return number == null ? '' : '$number';
  }

  bool get _canProxy {
    if (_editing) return widget.record!.proxiable;
    return proxiableTypes.contains(_type);
  }

  DnsRecordInput _buildInput() {
    return DnsRecordInput(
      type: _type,
      name: normalizeRecordName(_nameController.text, widget.zone.name),
      content: _contentController.text.trim(),
      ttl: _ttl,
      proxied: _canProxy && _proxied,
      priority: int.tryParse(_priorityController.text.trim()),
      comment: _commentController.text.trim(),
      weight: int.tryParse(_weightController.text.trim()),
      port: int.tryParse(_portController.text.trim()),
      target: _targetController.text.trim(),
      caaFlags: int.tryParse(_flagsController.text.trim()),
      caaTag: _tagController.text.trim(),
      caaValue: _valueController.text.trim(),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final input = _buildInput();
    final validationError = validateRecordInput(input);
    if (validationError != null) {
      setState(() => _submitError = validationError);
      return;
    }

    setState(() {
      _saving = true;
      _submitError = null;
    });
    try {
      if (_editing) {
        await widget.api.updateDnsRecord(
          widget.zone.id,
          widget.record!.id,
          input,
        );
      } else {
        await widget.api.createDnsRecord(widget.zone.id, input);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitError = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ttlLocked = _canProxy && _proxied;
    final compact = MediaQuery.sizeOf(context).width < 320;
    final ttlOptions = {...ttlChoices, _ttl}.toList()..sort();
    return WatchScaffold(
      title: _editing ? '编辑记录' : '添加记录',
      subtitle: widget.zone.name,
      bottom: WatchButton(
        label: _editing ? '保存修改' : '创建记录',
        icon: Icons.check_rounded,
        loading: _saving,
        onPressed: _saving ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_submitError != null) ...[
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A2323),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: WatchColors.danger),
                  ),
                  child: Text(
                    _submitError!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _sectionTitle('类型'),
              const SizedBox(height: 8),
              _TypePicker(
                type: _type,
                enabled: !_editing && !_saving,
                onChanged: (type) => setState(() {
                  _type = type;
                  if (!proxiableTypes.contains(type)) _proxied = false;
                  _submitError = null;
                }),
              ),
              if (_editing) ...[
                const SizedBox(height: 5),
                Text(
                  '已有记录不能更改类型',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontSize: 13.5),
                ),
              ],
              const SizedBox(height: 14),
              _sectionTitle('名称'),
              const SizedBox(height: 8),
              _textField(
                controller: _nameController,
                hint: '@ 或 www',
                helper: '可只填前缀，保存时自动补上 .${widget.zone.name}',
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              ..._typeSpecificFields(),
              if (_canProxy) ...[
                const SizedBox(height: 8),
                WatchCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _proxied
                            ? Icons.cloud_rounded
                            : Icons.cloud_off_rounded,
                        color: _proxied
                            ? WatchColors.yellow
                            : WatchColors.muted,
                        size: 31,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '小黄云代理',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              _proxied ? '经过 Cloudflare 加速与防护' : '仅 DNS 解析',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontSize: 13.5),
                            ),
                          ],
                        ),
                      ),
                      Transform.scale(
                        scale: 1.15,
                        child: Switch(
                          value: _proxied,
                          activeThumbColor: WatchColors.yellow,
                          activeTrackColor: WatchColors.primaryDark,
                          onChanged: _saving
                              ? null
                              : (value) => setState(() {
                                  _proxied = value;
                                  if (value) _ttl = 1;
                                }),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _sectionTitle('TTL'),
              const SizedBox(height: 8),
              Opacity(
                opacity: ttlLocked ? 0.58 : 1,
                child: SizedBox(
                  height: compact ? 36 : 43,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: ttlOptions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final value = ttlOptions[index];
                      final selected = value == _ttl;
                      return Material(
                        color: selected
                            ? WatchColors.yellow
                            : WatchColors.surfaceBright,
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: _saving || ttlLocked
                              ? null
                              : () => setState(() => _ttl = value),
                          child: Container(
                            constraints: BoxConstraints(
                              minWidth: compact ? 54 : 62,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 10 : 12,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: selected
                                    ? WatchColors.yellow
                                    : WatchColors.border,
                              ),
                            ),
                            child: Text(
                              ttlLabel(value),
                              style: TextStyle(
                                color: selected
                                    ? const Color(0xFF201200)
                                    : WatchColors.text,
                                fontSize: compact ? 13.5 : 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (ttlLocked)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '代理开启时 Cloudflare 自动控制 TTL',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontSize: 13.5),
                  ),
                ),
              const SizedBox(height: 14),
              _sectionTitle('备注（可选）'),
              const SizedBox(height: 8),
              _textField(
                controller: _commentController,
                hint: '例如：网站主服务',
                maxLength: 500,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _typeSpecificFields() {
    if (_type == 'SRV') {
      return [
        Row(
          children: [
            Expanded(
              child: _labeledNumberField('优先级', _priorityController, '0'),
            ),
            const SizedBox(width: 10),
            Expanded(child: _labeledNumberField('权重', _weightController, '0')),
          ],
        ),
        const SizedBox(height: 12),
        _labeledNumberField('端口', _portController, '443'),
        const SizedBox(height: 12),
        _sectionTitle('目标主机'),
        const SizedBox(height: 8),
        _textField(
          controller: _targetController,
          hint: 'service.example.com',
          textInputAction: TextInputAction.next,
        ),
      ];
    }

    if (_type == 'CAA') {
      return [
        _labeledNumberField('Flags', _flagsController, '0', max: 255),
        const SizedBox(height: 12),
        _sectionTitle('Tag'),
        const SizedBox(height: 8),
        _textField(
          controller: _tagController,
          hint: 'issue / issuewild / iodef',
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _sectionTitle('Value'),
        const SizedBox(height: 8),
        _textField(
          controller: _valueController,
          hint: 'letsencrypt.org',
          textInputAction: TextInputAction.next,
        ),
      ];
    }

    return [
      _sectionTitle(_contentLabel()),
      const SizedBox(height: 8),
      _textField(
        controller: _contentController,
        hint: _contentHint(),
        keyboardType: _type == 'A' || _type == 'AAAA'
            ? TextInputType.url
            : TextInputType.text,
        minLines: _type == 'TXT' ? 2 : 1,
        maxLines: _type == 'TXT' ? 4 : 1,
        textInputAction: _type == 'TXT'
            ? TextInputAction.newline
            : TextInputAction.next,
      ),
      if (_type == 'MX') ...[
        const SizedBox(height: 12),
        _labeledNumberField('优先级', _priorityController, '10'),
      ],
    ];
  }

  Widget _labeledNumberField(
    String label,
    TextEditingController controller,
    String hint, {
    int? max,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(label),
        const SizedBox(height: 8),
        _textField(
          controller: controller,
          hint: hint,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: max == null ? 5 : 3,
          textInputAction: TextInputAction.next,
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    final compact = MediaQuery.sizeOf(context).width < 320;
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: WatchColors.yellow,
        fontSize: compact ? 16.5 : null,
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    String? helper,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    List<TextInputFormatter>? inputFormatters,
    int minLines = 1,
    int? maxLines = 1,
    int? maxLength,
  }) {
    final compact = MediaQuery.sizeOf(context).width < 320;
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      autocorrect: false,
      enableSuggestions: false,
      style: TextStyle(
        fontSize: compact ? 15.5 : 17.5,
        fontWeight: FontWeight.w700,
        color: WatchColors.text,
      ),
      decoration: InputDecoration(
        hintText: hint,
        helperText: helper,
        counterText: '',
        contentPadding: EdgeInsets.symmetric(
          horizontal: compact ? 15 : 18,
          vertical: compact ? 11 : 17,
        ),
      ),
    );
  }

  String _contentLabel() {
    return switch (_type) {
      'A' => 'IPv4 地址',
      'AAAA' => 'IPv6 地址',
      'CNAME' => '目标主机',
      'TXT' => 'TXT 内容',
      'MX' => '邮件服务器',
      'NS' => 'NS 主机',
      _ => '记录内容',
    };
  }

  String _contentHint() {
    return switch (_type) {
      'A' => '203.0.113.10',
      'AAAA' => '2001:db8::10',
      'CNAME' => 'target.example.com',
      'TXT' => 'v=spf1 include:example.com ~all',
      'MX' => 'mx.example.com',
      'NS' => 'ns1.example.com',
      _ => '记录内容',
    };
  }
}

class _TypePicker extends StatelessWidget {
  const _TypePicker({
    required this.type,
    required this.enabled,
    required this.onChanged,
  });

  final String type;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final types = commonRecordTypes.contains(type)
        ? commonRecordTypes
        : [...commonRecordTypes, type];
    final compact = MediaQuery.sizeOf(context).width < 320;
    return Wrap(
      spacing: compact ? 6 : 8,
      runSpacing: compact ? 6 : 8,
      children: [
        for (final item in types)
          _TypeOption(
            label: item,
            selected: item == type,
            enabled: enabled,
            onTap: () => onChanged(item),
          ),
      ],
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 320;
    return Opacity(
      opacity: enabled || selected ? 1 : 0.45,
      child: Material(
        color: selected ? WatchColors.yellow : WatchColors.surfaceBright,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: enabled ? onTap : null,
          child: Container(
            width: compact
                ? (label.length > 4 ? 60 : 48)
                : (label.length > 4 ? 82 : 70),
            height: compact ? 38 : 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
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
      ),
    );
  }
}
