// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'apps.dart';
import 'control.dart';
import 'models.dart';
import 'platform.dart';
import 'rules.dart';
import 'state.dart';
import 'strings.dart';
import 'theme.dart';
import 'ui.dart';

/// Where what the phone opens goes: one list of rules, shown simply or as
/// the JSON the engine keeps. Both are the same list.
class RoutingScreen extends StatefulWidget {
  const RoutingScreen({super.key, required this.state});

  final AppState state;

  @override
  State<RoutingScreen> createState() => _RoutingScreenState();
}

class _RoutingScreenState extends State<RoutingScreen> {
  bool _json = false;
  final _text = TextEditingController();

  /// Whether the JSON was changed and not saved.
  bool _dirty = false;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _text.text = pretty(state.routing);
    state.addListener(_follow);
  }

  @override
  void dispose() {
    state.removeListener(_follow);
    _text.dispose();
    super.dispose();
  }

  /// The JSON follows the settings while it has not been changed here.
  void _follow() {
    if (!_dirty && mounted) _text.text = pretty(state.routing);
  }

  Future<bool> _leaveJson() async {
    if (!_dirty) return true;
    final s = S.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(s.discardQuestion),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.discard)),
        ],
      ),
    );
    if (sure != true) return false;
    setState(() {
      _dirty = false;
      _text.text = pretty(state.routing);
    });
    return true;
  }

  Future<void> _show(bool json) async {
    if (json == _json) return;
    if (!json && !await _leaveJson()) return;
    setState(() => _json = json);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (popped, _) async {
        if (popped) return;
        final navigator = Navigator.of(context);
        if (await _leaveJson()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.routing),
          actions: [
            IconButton(
              tooltip: s.routingHelpTitle,
              icon: const Icon(Icons.help_outline),
              onPressed: () => showHelp(context, s.routingHelpTitle, s.routingHelpBody),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Segments<bool>(
                  options: [(false, s.simple), (true, s.advancedJson)],
                  selected: _json,
                  onChanged: _show,
                ),
              ),
              Expanded(
                child: _json
                    ? _JsonRouting(
                        state: state,
                        text: _text,
                        onChanged: () => setState(() => _dirty = true),
                        onSaved: () => setState(() => _dirty = false),
                      )
                    : _SimpleRouting(state: state, onAdvanced: () => _show(true)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A routing as the JSON editor shows it.
String pretty(Map<String, Object?> routing) => const JsonEncoder.withIndent('  ').convert(routing);

/// The rules, one under another, each with what it does; the order is
/// changed by dragging. Under them what happens to everything else, a way
/// to add a rule, and a way to see where a site goes.
class _SimpleRouting extends StatelessWidget {
  const _SimpleRouting({required this.state, required this.onAdvanced});

  final AppState state;
  final VoidCallback onAdvanced;

  Future<void> _put(BuildContext context, List<RouteRule> rules, {RuleAction? otherwise}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.setRules(rules, otherwise: otherwise);
    } on ControlError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit(BuildContext context, List<RouteRule> rules, int? index) async {
    if (index != null && rules[index].kind == RuleKind.advanced) {
      onAdvanced();
      return;
    }
    final edit = await showModalBottomSheet<_Edit>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RuleSheet(state: state, rule: index == null ? null : rules[index]),
    );
    if (edit == null || !context.mounted) return;
    final list = [...rules];
    if (edit.delete && index != null) {
      list.removeAt(index);
    } else if (edit.rule != null) {
      if (index == null) {
        list.add(edit.rule!);
      } else {
        list[index] = edit.rule!;
      }
    } else {
      return;
    }
    await _put(context, list);
  }

  Future<void> _otherwise(BuildContext context) async {
    final s = S.of(context);
    final chosen = await showModalBottomSheet<RuleAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.everythingElse, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              RadioGroup<RuleAction>(
                groupValue: state.otherwise,
                onChanged: (a) => Navigator.pop(context, a),
                child: Column(
                  children: [
                    for (final a in const [RuleAction.tunnel, RuleAction.direct, RuleAction.block])
                      RadioListTile<RuleAction>(value: a, title: Text(s.actionName(a)), subtitle: Text(s.actionBody(a))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && context.mounted) await _put(context, state.rules, otherwise: chosen);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final rules = state.rules;
        return ReorderableListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          buildDefaultDragHandles: false,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // On a phone the tunnel is the app's, and it can leave apps
              // out of it; on a computer it is the system's.
              if (!onDesktop) ...[
                Group(
                  children: [
                    GroupTile(
                      title: s.appsTitle,
                      subtitle: s.appsSummary(state.appsMode, state.appsChosen.length),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppsScreen(state: state))),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.rulesHeading, style: theme.textTheme.titleMedium),
                    Text(s.rulesOrder, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          itemCount: rules.length,
          proxyDecorator: (child, _, _) => Material(elevation: 4, borderRadius: BorderRadius.circular(16), child: child),
          onReorderItem: (from, to) {
            final list = [...rules];
            list.insert(to, list.removeAt(from));
            _put(context, list);
          },
          itemBuilder: (context, i) => _RuleRow(
            key: ValueKey('rule-$i-${jsonEncode(rules[i].toJson())}'),
            state: state,
            rule: rules[i],
            index: i,
            first: i == 0,
            onTap: () => _edit(context, rules, i),
          ),
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _OtherwiseRow(state: state, alone: rules.isEmpty, onTap: () => _otherwise(context)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _edit(context, rules, null),
                icon: const Icon(Icons.add),
                label: Text(s.addRule),
              ),
              const SizedBox(height: 20),
              _TryBox(state: state),
            ],
          ),
        );
      },
    );
  }
}

/// What a rule is about, in a line, and under it a few words more.
(String, String, TextDirection?) describe(S s, RouteRule rule) => switch (rule.kind) {
      RuleKind.site => (rule.values.first, rule.values.length > 1 ? s.andMore(rule.values.length - 1) : s.siteDetail, TextDirection.ltr),
      RuleKind.country => (s.countrySites(s.countryName(rule.values.first)), s.countryDetail, null),
      RuleKind.list => (s.listName(rule.values.first), s.listDetail, null),
      RuleKind.ip => (rule.values.join(' '), s.ipDetail, TextDirection.ltr),
      RuleKind.home => (s.kindName(RuleKind.home), s.homeDetail, null),
      RuleKind.torrent => (s.kindName(RuleKind.torrent), s.torrentDetail, null),
      RuleKind.advanced => (s.kindName(RuleKind.advanced), s.advancedDetail, null),
    };

/// The name of the profile a rule sends through, or its id.
String serverName(AppState state, String id) {
  for (final p in state.profiles) {
    if (p.id == id) return p.name.isEmpty ? p.id : p.name;
  }
  return id;
}

/// What a rule does, in a pill coloured for it.
Widget actionTag(BuildContext context, AppState state, RuleAction action, {String server = ''}) {
  final s = S.of(context);
  final scheme = Theme.of(context).colorScheme;
  final signal = Signal.of(context);
  final (ink, ground) = switch (action) {
    RuleAction.direct => (signal.connectedText, signal.connected.withValues(alpha: 0.14)),
    RuleAction.block => (signal.failure, signal.failure.withValues(alpha: 0.12)),
    _ => (scheme.primary, scheme.secondaryContainer),
  };
  // A long server's name is cut short: the rule's own words come first.
  return ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 128),
    child: Tag(
      text: s.actionName(action, server: action == RuleAction.server ? serverName(state, server) : ''),
      color: ink,
      background: ground,
    ),
  );
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({super.key, required this.state, required this.rule, required this.index, required this.first, required this.onTap});

  final AppState state;
  final RouteRule rule;
  final int index;
  final bool first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (title, detail, direction) = describe(s, rule);
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: first ? const BorderRadius.vertical(top: Radius.circular(16)) : BorderRadius.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!first) const Divider(height: 1),
          InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 0, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            textDirection: direction,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(detail, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    actionTag(context, state, rule.action, server: rule.server),
                    ReorderableDragStartListener(
                      index: index,
                      child: Semantics(
                        label: s.moveDown,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.drag_handle, color: scheme.outline),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What happens to what no rule fits: always the last row.
class _OtherwiseRow extends StatelessWidget {
  const _OtherwiseRow({required this.state, required this.alone, required this.onTap});

  final AppState state;
  final bool alone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: alone ? BorderRadius.circular(16) : const BorderRadius.vertical(bottom: Radius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!alone) const Divider(height: 1),
          InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 48, 6),
                child: Row(
                  children: [
                    Expanded(child: Text(s.everythingElse, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700))),
                    actionTag(context, state, state.otherwise),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A site written in, and what the rules make of it.
class _TryBox extends StatefulWidget {
  const _TryBox({required this.state});

  final AppState state;

  @override
  State<_TryBox> createState() => _TryBoxState();
}

class _TryBoxState extends State<_TryBox> {
  final _text = TextEditingController();
  String? _answer;
  bool _failed = false;
  bool _asking = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _try() async {
    final s = S.of(context);
    var site = _text.text.trim();
    site = site.replaceFirst(RegExp(r'^[a-zA-Z]+://'), '').split('/').first;
    if (site.isEmpty) return;
    setState(() => _asking = true);
    try {
      final d = await widget.state.check(site);
      final rules = widget.state.rules;
      final n = d.rule;
      final by = n != null && n <= rules.length ? s.byRule(n, describe(s, rules[n - 1]).$1) : s.byOtherwise;
      final action = s.actionName(d.action, server: d.action == RuleAction.server ? serverName(widget.state, d.outbound) : '');
      setState(() {
        _answer = s.decided(action, by);
        _failed = false;
      });
    } on ControlError catch (e) {
      setState(() {
        _answer = e.message;
        _failed = true;
      });
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final signal = Signal.of(context);
    return Group(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.tryLabel, style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('try'),
                      controller: _text,
                      textDirection: TextDirection.ltr,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      decoration: const InputDecoration(hintText: 'example.com', isDense: true),
                      onSubmitted: (_) => _try(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed: _asking ? null : _try,
                    child: Text(s.tryIt),
                  ),
                ],
              ),
              if (_answer != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _answer!,
                    style: theme.textTheme.bodyMedium?.copyWith(color: _failed ? signal.failure : signal.connectedText, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What the rule sheet gives back: a rule, or that the rule is to go.
class _Edit {
  const _Edit.rule(RouteRule this.rule) : delete = false;
  const _Edit.delete()
      : rule = null,
        delete = true;

  final RouteRule? rule;
  final bool delete;
}

/// A rule made or changed: what it is about, and what happens to it.
class _RuleSheet extends StatefulWidget {
  const _RuleSheet({required this.state, this.rule});

  final AppState state;
  final RouteRule? rule;

  @override
  State<_RuleSheet> createState() => _RuleSheetState();
}

class _RuleSheetState extends State<_RuleSheet> {
  late RuleKind _kind = widget.rule?.kind ?? RuleKind.site;
  late final _sites = TextEditingController(text: widget.rule?.kind == RuleKind.site ? widget.rule!.values.join(' ') : '');
  late final _addresses = TextEditingController(text: widget.rule?.kind == RuleKind.ip ? widget.rule!.values.join(' ') : '');
  late String _country = widget.rule?.kind == RuleKind.country ? widget.rule!.values.first : '';
  late String _list = widget.rule?.kind == RuleKind.list ? widget.rule!.values.first : '';
  late RuleAction _action = widget.rule?.action ?? RuleAction.direct;
  late String _server = widget.rule?.server ?? '';
  String? _error;

  @override
  void dispose() {
    _sites.dispose();
    _addresses.dispose();
    super.dispose();
  }

  void _done() {
    final s = S.of(context);
    List<String>? values;
    switch (_kind) {
      case RuleKind.site:
        values = parseSites(_sites.text);
        if (values == null) return setState(() => _error = s.badSites);
      case RuleKind.ip:
        values = parseAddresses(_addresses.text);
        if (values == null) return setState(() => _error = s.badAddresses);
      case RuleKind.country:
        if (_country.isEmpty) return setState(() => _error = s.chooseOne);
        values = [_country];
      case RuleKind.list:
        if (_list.isEmpty) return setState(() => _error = s.chooseOne);
        values = [_list];
      case RuleKind.home || RuleKind.torrent || RuleKind.advanced:
        values = const [];
    }
    var server = '';
    if (_action == RuleAction.server) {
      server = _server.isNotEmpty ? _server : (widget.state.profiles.isEmpty ? '' : widget.state.profiles.first.id);
      if (server.isEmpty) return setState(() => _error = s.noOtherServer);
    }
    Navigator.pop(context, _Edit.rule(RouteRule(kind: _kind, values: values, action: _action, server: server)));
  }

  Future<void> _pickCountry() async {
    final code = await pickCountry(context, widget.state, _country);
    if (code != null) {
      setState(() {
        _country = code;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final profiles = widget.state.profiles;
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(text, style: theme.textTheme.labelLarge),
        );
    final field = switch (_kind) {
      RuleKind.site => TextField(
          key: const ValueKey('sites'),
          controller: _sites,
          textDirection: TextDirection.ltr,
          keyboardType: TextInputType.url,
          autocorrect: false,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: s.sitesLabel, hintText: 'example.com', helperText: s.sitesHelp, helperMaxLines: 3, errorText: _error, errorMaxLines: 3),
          onChanged: (_) => setState(() => _error = null),
        ),
      RuleKind.ip => TextField(
          key: const ValueKey('addresses'),
          controller: _addresses,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: s.ipsLabel, hintText: '1.2.3.0/24', helperText: s.ipsHelp, helperMaxLines: 3, errorText: _error, errorMaxLines: 3),
          onChanged: (_) => setState(() => _error = null),
        ),
      RuleKind.country => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              children: [
                GroupTile(
                  title: s.countryLabel,
                  value: _country.isEmpty ? s.chooseOne : s.countryName(_country),
                  onTap: _pickCountry,
                ),
              ],
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_error!, style: TextStyle(color: scheme.error))),
          ],
        ),
      RuleKind.list => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in readyLists)
                  ChoiceChip(
                    label: Text(s.listName(tag)),
                    selected: _list == tag,
                    onSelected: (_) => setState(() {
                      _list = tag;
                      _error = null;
                    }),
                  ),
              ],
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_error!, style: TextStyle(color: scheme.error))),
          ],
        ),
      RuleKind.home => Text(s.homeHelp, style: theme.textTheme.bodyMedium),
      RuleKind.torrent || RuleKind.advanced => Text(s.torrentHelp, style: theme.textTheme.bodyMedium),
    };
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.rule == null ? s.newRule : s.editRule, style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              label(s.whatQuestion),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kind in const [RuleKind.site, RuleKind.country, RuleKind.list, RuleKind.ip, RuleKind.home, RuleKind.torrent])
                    ChoiceChip(
                      label: Text(s.kindName(kind)),
                      selected: _kind == kind,
                      onSelected: (_) => setState(() {
                        _kind = kind;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              field,
              const SizedBox(height: 20),
              label(s.whatHappens),
              RadioGroup<RuleAction>(
                groupValue: _action,
                onChanged: (a) => setState(() {
                  _action = a ?? RuleAction.tunnel;
                  _error = null;
                }),
                child: Column(
                  children: [
                    for (final a in RuleAction.values)
                      RadioListTile<RuleAction>(
                        contentPadding: EdgeInsets.zero,
                        value: a,
                        title: Text(s.actionName(a)),
                        subtitle: Text(s.actionBody(a), style: theme.textTheme.bodySmall),
                      ),
                  ],
                ),
              ),
              if (_action == RuleAction.server)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 48),
                  child: profiles.isEmpty
                      ? Text(s.noOtherServer, style: TextStyle(color: scheme.error))
                      : DropdownButton<String>(
                          isExpanded: true,
                          value: profiles.any((p) => p.id == _server) ? _server : profiles.first.id,
                          items: [
                            for (final p in profiles) DropdownMenuItem(value: p.id, child: Text(p.name.isEmpty ? p.id : p.name)),
                          ],
                          onChanged: (id) => setState(() => _server = id ?? ''),
                        ),
                ),
              if (_action == RuleAction.server && _error == s.noOtherServer && profiles.isNotEmpty)
                Text(_error!, style: TextStyle(color: scheme.error)),
              const SizedBox(height: 20),
              FilledButton(onPressed: _done, child: Text(widget.rule == null ? s.add : s.save)),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (widget.rule != null)
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: scheme.error),
                      onPressed: () => Navigator.pop(context, const _Edit.delete()),
                      child: Text(s.delete),
                    ),
                  const Spacer(),
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A country: one of those where the internet is censored, by name, or
/// another by its code.
Future<String?> pickCountry(BuildContext context, AppState state, String current) async {
  final s = S.of(context);
  const other = '*';
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(s.kindName(RuleKind.country)),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (code) => Navigator.pop(context, code),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final code in [...countries, if (current.isNotEmpty && !countries.contains(current)) current, other])
                RadioListTile<String>(value: code, title: Text(code == other ? s.otherCountry : s.countryName(code))),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen == null || !context.mounted) return null;
  if (chosen != other) return chosen;
  return showDialog<String>(context: context, builder: (_) => _CountryCodeDialog(state: state));
}

/// A country by its two-letter code, as the engine knows it.
class _CountryCodeDialog extends StatefulWidget {
  const _CountryCodeDialog({required this.state});

  final AppState state;

  @override
  State<_CountryCodeDialog> createState() => _CountryCodeDialogState();
}

class _CountryCodeDialogState extends State<_CountryCodeDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    final s = S.of(context);
    final code = _text.text.trim().toLowerCase();
    try {
      await widget.state.loadCountries();
    } catch (_) {
      // Without the engine's list, what looks like a code is taken; the
      // engine refuses a list it does not have.
    }
    final known = widget.state.engineCountries;
    if (!RegExp(r'^[a-z]{2}$').hasMatch(code) || (known.isNotEmpty && !known.contains(code))) {
      setState(() => _error = s.noSuchCountry);
      return;
    }
    if (mounted) Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.otherCountry),
      content: TextField(
        controller: _text,
        autofocus: true,
        textDirection: TextDirection.ltr,
        maxLength: 2,
        decoration: InputDecoration(hintText: s.countryCodeHint, errorText: _error),
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        TextButton(onPressed: _done, child: Text(s.save)),
      ],
    );
  }
}

/// The routing as JSON: written, checked by the engine, saved; and an Xray
/// or v2rayNG routing brought in to be looked at before it is saved.
class _JsonRouting extends StatefulWidget {
  const _JsonRouting({required this.state, required this.text, required this.onChanged, required this.onSaved});

  final AppState state;
  final TextEditingController text;
  final VoidCallback onChanged;
  final VoidCallback onSaved;

  @override
  State<_JsonRouting> createState() => _JsonRoutingState();
}

class _JsonRoutingState extends State<_JsonRouting> {
  String? _refused;

  /// What was last done, said where the state of the JSON is said: that it
  /// was saved, or brought in and not saved yet.
  String? _note;
  bool _busy = false;

  /// The routing written, or why it is none.
  (Map<String, Object?>?, String?) _read(S s) {
    try {
      final value = jsonDecode(widget.text.text);
      if (value is! Map || (value['rules'] != null && value['rules'] is! List)) return (null, s.notRouting);
      return (value.cast<String, Object?>(), null);
    } on FormatException catch (e) {
      return (null, e.message);
    }
  }

  Future<void> _save() async {
    final s = S.of(context);
    final (routing, why) = _read(s);
    if (routing == null) return setState(() => _refused = why);
    setState(() => _busy = true);
    try {
      // The engine says whether it can use the rules before they are kept.
      await widget.state.check('example.com', routing: routing);
      await widget.state.setRouting(routing);
      widget.onSaved();
      widget.text.text = pretty(widget.state.routing);
      setState(() {
        _refused = null;
        _note = s.saved;
      });
    } on ControlError catch (e) {
      setState(() => _refused = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final s = S.of(context);
    final result = await Navigator.of(context).push(MaterialPageRoute<XrayImport>(builder: (_) => XrayScreen(state: widget.state)));
    if (result == null || !mounted) return;
    final (current, _) = _read(s);
    final routing = Map<String, Object?>.from(current ?? widget.state.routing)
      ..remove('rules')
      ..remove('domain_strategy')
      ..remove('default')
      ..addAll(result.routing);
    widget.text.text = pretty(routing);
    widget.onChanged();
    setState(() {
      _refused = null;
      _note = s.importedToSave(result.rules);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final signal = Signal.of(context);
    final (routing, why) = _read(s);
    final rules = routing?['rules'] is List ? (routing!['rules'] as List).length : 0;
    final problem = _refused ?? why;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text(s.jsonNote, style: theme.textTheme.bodySmall),
        const SizedBox(height: 10),
        TextField(
          key: const ValueKey('json'),
          controller: widget.text,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.multiline,
          minLines: 12,
          maxLines: 22,
          style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', color: theme.colorScheme.onSurface, height: 1.5),
          decoration: InputDecoration(filled: true, fillColor: theme.colorScheme.surfaceContainerLowest),
          onChanged: (_) {
            widget.onChanged();
            setState(() {
              _refused = null;
              _note = null;
            });
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(problem == null ? Icons.check : Icons.error_outline, size: 18, color: problem == null ? signal.connectedText : signal.failure),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                problem == null ? _note ?? s.jsonOk(rules) : s.jsonBad(problem),
                style: theme.textTheme.bodyMedium?.copyWith(color: problem == null ? signal.connectedText : signal.failure),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy || why != null ? null : _save, child: Text(s.save)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 8)),
                onPressed: _import,
                child: Text(s.importXray, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 8)),
                onPressed: () => showHelp(context, s.formatHelp, s.formatHelpBody, code: _example),
                child: Text(s.formatHelp, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

const _example = '''{
  "rules": [
    { "list": ["private"], "action": "direct" },
    { "domain_suffix": ["example.com"],
      "action": "block" },
    { "domain": ["geosite:telegram"],
      "outbound": "my-server" }
  ],
  "default": "tunnel"
}''';

/// A few paragraphs of help, and an example to copy from.
Future<void> showHelp(BuildContext context, String title, String body, {String? code}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Text(body, style: theme.textTheme.bodyMedium),
                  if (code != null) ...[
                    const SizedBox(height: 16),
                    DecoratedBox(
                      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SelectableText(
                          code,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', color: theme.colorScheme.onSurface),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(S.of(context).close)),
                ],
              ),
            ),
          ),
        );
      },
    );

/// An Xray routing pasted in, each of its outbounds that go through a
/// tunnel given a profile, and made into rules for the JSON editor: none
/// is kept until the editor is saved.
class XrayScreen extends StatefulWidget {
  const XrayScreen({super.key, required this.state});

  final AppState state;

  @override
  State<XrayScreen> createState() => _XrayScreenState();
}

class _XrayScreenState extends State<XrayScreen> {
  final _text = TextEditingController();
  List<String> _tags = const [];
  final Map<String, String> _through = {};
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _changed(String text) {
    final tags = xrayTunnelTags(text);
    setState(() {
      _tags = tags;
      _through.removeWhere((tag, _) => !tags.contains(tag));
      _error = null;
    });
  }

  Future<void> _import() async {
    final s = S.of(context);
    setState(() => _busy = true);
    try {
      final outbounds = {
        for (final e in _through.entries)
          if (e.value.isNotEmpty) e.key: e.value,
      };
      final result = await widget.state.importXray(_text.text, outbounds: outbounds);
      if (!mounted) return;
      if (result.warnings.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(s.rulesImported(result.rules)),
            content: SingleChildScrollView(
              child: Text(
                '${s.differently}\n\n${result.warnings.map((w) => '• $w').join('\n')}',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
          ),
        );
      }
      if (mounted) Navigator.pop(context, result);
    } on ControlError catch (e) {
      setState(() => _error = e.message.isEmpty ? s.notXray : '${s.notXray}\n${e.message}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final profiles = widget.state.profiles;
    return Scaffold(
      appBar: AppBar(title: Text(s.importXray)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(s.importXrayBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            textDirection: TextDirection.ltr,
            minLines: 6,
            maxLines: 14,
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace', color: theme.colorScheme.onSurface),
            decoration: InputDecoration(hintText: s.xrayHint, errorText: _error, errorMaxLines: 6),
            onChanged: _changed,
          ),
          for (final tag in _tags) ...[
            const SizedBox(height: 16),
            Text(s.xrayOutbound(tag), style: theme.textTheme.titleSmall),
            DropdownButton<String>(
              isExpanded: true,
              value: _through[tag] ?? '',
              items: [
                DropdownMenuItem(value: '', child: Text(s.connectedProfile)),
                for (final p in profiles) DropdownMenuItem(value: p.id, child: Text(p.name.isEmpty ? p.id : p.name)),
              ],
              onChanged: (id) => setState(() => _through[tag] = id ?? ''),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: _busy || _text.text.trim().isEmpty ? null : _import, child: Text(s.importNow)),
        ],
      ),
    );
  }
}
