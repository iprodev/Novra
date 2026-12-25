// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'rules.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// What holds of how the ways through a CDN and over TLS begin, of the profiles
/// that have them, by the profile's id: asked for when it is shown, and again when
/// the profiles, the settings or the connection change. Of an engine that does
/// not say, nothing.
class CdnNowBuilder extends StatefulWidget {
  const CdnNowBuilder({super.key, required this.state, required this.builder});

  final AppState state;
  final Widget Function(BuildContext context, Map<String, CdnNow> now) builder;

  @override
  State<CdnNowBuilder> createState() => _CdnNowBuilderState();
}

class _CdnNowBuilderState extends State<CdnNowBuilder> {
  Map<String, CdnNow> _now = const {};

  /// What was asked about last: an answer to what was asked before it is
  /// late, and left.
  Object? _asked;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_changed);
    _changed();
  }

  @override
  void dispose() {
    widget.state.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final state = widget.state;
    // The settings are another object once the engine has taken them.
    final about = (state.profiles, state.status.state, state.settings);
    if (about == _asked) return;
    _asked = about;
    unawaited(_ask(about));
  }

  Future<void> _ask(Object about) async {
    final now = <String, CdnNow>{};
    for (final p in widget.state.profiles) {
      if (!AppState.hasNamedWay(p)) continue;
      try {
        now[p.id] = await widget.state.cdnNow(p.id);
      } catch (_) {
        // An engine from before it was asked for this, or one that is gone.
      }
    }
    if (mounted && _asked == about) setState(() => _now = now);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}

/// How the ways through a CDN and over TLS begin where the network stops them by
/// their name: the names shown in the server's place, how far such a message
/// goes to the CDN, where one that goes in two parts is cut, and the forms of the
/// first message in the order they are tried.
/// Each says where it comes from; what the user sets goes before what the
/// server gives, and can be taken back.
class CdnStartScreen extends StatefulWidget {
  const CdnStartScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CdnStartScreen> createState() => _CdnStartScreenState();
}

class _CdnStartScreenState extends State<CdnStartScreen> {
  /// The server whose settings are shown, of several.
  (String, String)? _server;

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _set({List<String>? names, int? ttl, int? split, int? record, List<String>? forms}) async {
    try {
      await widget.state.setCdn(names: names, ttl: ttl, split: split, record: record, forms: forms);
    } catch (e) {
      if (mounted) _say(e is ControlError ? e.message : '$e');
    }
  }

  Future<void> _editNames(List<String> names) async {
    final s = S.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => EditDialog(
        title: s.cdnNames,
        help: s.cdnNamesBody,
        text: names.join('\n'),
        wrong: (text) {
          for (final name in namesIn(text)) {
            if (!isShownName(name)) return s.cdnBadName(name);
          }
          return null;
        },
      ),
    );
    if (text != null) await _set(names: namesIn(text));
  }

  /// Asks for a number of at most [most], 0 or nothing for automatic.
  Future<void> _editNumber({required String title, required String help, required int now, required int most, required Future<void> Function(int? n) put}) async {
    final text = await showDialog<String>(
      context: context,
      builder: (context) => EditDialog(
        title: title,
        help: help,
        text: now > 0 ? '$now' : '',
        number: true,
        wrong: (text) {
          final n = numberIn(text);
          return n == null || n > most ? help : null;
        },
      ),
    );
    if (text != null) await put(numberIn(text));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) => CdnNowBuilder(
        state: widget.state,
        builder: (context, now) => _page(context, now),
      ),
    );
  }

  Widget _page(BuildContext context, Map<String, CdnNow> now) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final state = widget.state;
    Widget note(String text, {Color? color, IconData? icon}) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) Padding(padding: const EdgeInsetsDirectional.only(end: 10, top: 2), child: Icon(icon, size: 20, color: color)),
              Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: color ?? theme.colorScheme.onSurfaceVariant))),
            ],
          ),
        );

    // Each server of each profile, whose panel may be another's.
    final servers = [
      for (final p in state.profiles)
        for (final sv in now[p.id]?.servers ?? const <CdnServer>[]) (key: (p.id, sv.host), profile: p, server: sv),
    ];
    final chosen = servers.where((sv) => sv.key == _server).firstOrNull ??
        servers.where((sv) => sv.profile.id == state.chosen).firstOrNull ??
        servers.firstOrNull;
    final server = chosen?.server;
    final initial = now.values.firstOrNull;
    // Without a server, or an engine that says what holds: the user's own,
    // else what comes with the app.
    final names = server?.names ?? (state.cdnNames.isNotEmpty ? state.cdnNames : initial?.names ?? const <String>[]);
    final namesFrom = server?.namesFrom ?? (state.cdnNames.isNotEmpty ? 'user' : 'initial');
    final ttl = server?.ttl ?? state.cdnTtl;
    final ttlFrom = server?.ttlFrom ?? (state.cdnTtl > 0 ? 'user' : 'initial');
    int first(int own, int? other) => own > 0 ? own : other ?? 0;
    final split = server?.split ?? first(state.cdnSplit, initial?.split);
    final splitFrom = server?.splitFrom ?? (state.cdnSplit > 0 ? 'user' : 'initial');
    final record = server?.record ?? first(state.cdnRecord, initial?.record);
    final recordFrom = server?.recordFrom ?? (state.cdnRecord > 0 ? 'user' : 'initial');
    final forms = server?.forms ?? (state.cdnForms.isNotEmpty ? state.cdnForms : initial?.forms ?? helloForms);
    final formsFrom = server?.formsFrom ?? (state.cdnForms.isNotEmpty ? 'user' : 'initial');
    final decoys = initial?.decoys ?? true;

    Widget back(String key, VoidCallback onTap) => GroupTile(
          key: ValueKey(key),
          title: s.cdnAutomatic,
          leading: const Icon(Icons.undo),
          chevron: false,
          onTap: onTap,
        );

    return SubScreen(
      title: s.cdnStartTitle,
      children: [
        note(s.cdnStartBody),
        if (server?.stops ?? false)
          note(
            [s.cdnStops, if (server!.shown.isNotEmpty && decoys) s.cdnShown(server.shown)].join('\n'),
            color: theme.colorScheme.primary,
            icon: Icons.shield_outlined,
          ),
        const SizedBox(height: 12),
        if (servers.length > 1) ...[
          DropdownButtonFormField<(String, String)>(
            key: const ValueKey('cdn-server'),
            initialValue: chosen!.key,
            isExpanded: true,
            decoration: InputDecoration(labelText: s.cdnServer, border: const OutlineInputBorder()),
            items: [
              for (final sv in servers)
                DropdownMenuItem(
                  value: sv.key,
                  child: Text(
                    servers.where((o) => o.profile.id == sv.profile.id).length > 1 ? '${sv.profile.shown} (${sv.server.host})' : sv.profile.shown,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (key) => setState(() => _server = key),
          ),
          const SizedBox(height: 24),
        ],
        if (decoys) ...[
          Group(
            heading: s.cdnNames,
            children: [
              GroupTile(
                key: const ValueKey('cdn-names'),
                title: names.join('  ·  '),
                titleDirection: TextDirection.ltr,
                subtitle: s.cdnFrom(namesFrom),
                onTap: () => _editNames(names),
              ),
              if (state.cdnNames.isNotEmpty) back('cdn-names-auto', () => _set(names: const [])),
            ],
          ),
          const SizedBox(height: 24),
          Group(
            heading: s.cdnTtl,
            children: [
              GroupTile(
                key: const ValueKey('cdn-ttl'),
                title: ttl > 0 ? s.number('$ttl') : s.cdnTtlAuto,
                subtitle: s.cdnFrom(ttlFrom),
                onTap: () => _editNumber(title: s.cdnTtl, help: s.cdnTtlBody, now: ttl, most: 64, put: (n) => _set(ttl: n)),
              ),
              if (state.cdnTtl > 0) back('cdn-ttl-auto', () => _set(ttl: 0)),
            ],
          ),
          const SizedBox(height: 24),
        ] else
          note(s.cdnNoDecoys, icon: Icons.info_outline),
        Group(
          heading: s.cdnTwo,
          children: [
            GroupTile(
              key: const ValueKey('cdn-split'),
              title: '${s.cdnSplit}: ${split > 0 ? s.number('$split') : s.dnsAuto}',
              subtitle: s.cdnFrom(splitFrom),
              onTap: () => _editNumber(title: s.cdnSplit, help: s.cdnSplitBody, now: split, most: 4, put: (n) => _set(split: n)),
            ),
            if (state.cdnSplit > 0) back('cdn-split-auto', () => _set(split: 0)),
            GroupTile(
              key: const ValueKey('cdn-record'),
              title: '${s.cdnRecord}: ${record > 0 ? s.number('$record') : s.dnsAuto}',
              subtitle: s.cdnFrom(recordFrom),
              onTap: () => _editNumber(title: s.cdnRecord, help: s.cdnRecordBody, now: record, most: 64, put: (n) => _set(record: n)),
            ),
            if (state.cdnRecord > 0) back('cdn-record-auto', () => _set(record: 0)),
          ],
        ),
        if (!(initial?.disorders ?? true)) note(s.cdnNoDisorder, icon: Icons.info_outline),
        const SizedBox(height: 24),
        Group(
          heading: s.cdnForms,
          children: [
            note('${s.cdnFrom(formsFrom)}. ${s.cdnFormsBody}'),
            _FormsOrder(
              forms: forms,
              onChanged: (forms) => forms.isEmpty ? _say(s.cdnNoForm) : _set(forms: forms),
            ),
            if (state.cdnForms.isNotEmpty) back('cdn-forms-auto', () => _set(forms: const [])),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// The forms of the first message: a tap turns one on or off, and dragged
/// by its handle it goes elsewhere in the order. Those that are off stand
/// where they were until the order is read again.
class _FormsOrder extends StatefulWidget {
  const _FormsOrder({required this.forms, required this.onChanged});

  /// Those that are on, in their order.
  final List<String> forms;

  /// Told those that are on, in their order, as the user has put them.
  final ValueChanged<List<String>> onChanged;

  @override
  State<_FormsOrder> createState() => _FormsOrderState();
}

class _FormsOrderState extends State<_FormsOrder> {
  late List<String> _order = _all(widget.forms);

  static List<String> _all(List<String> on) => [...on, for (final f in helloForms) if (!on.contains(f)) f];

  @override
  void didUpdateWidget(_FormsOrder old) {
    super.didUpdateWidget(old);
    // Of a change made here, what is off keeps its place.
    final here = [for (final f in _order) if (widget.forms.contains(f)) f];
    if (here.join(' ') != widget.forms.join(' ')) _order = _all(widget.forms);
  }

  void _put(List<String> order, Set<String> on) => widget.onChanged([for (final f in order) if (on.contains(f)) f]);

  void _move(int from, int to) {
    setState(() => _order.insert(to, _order.removeAt(from)));
    _put(_order, widget.forms.toSet());
  }

  void _toggle(String form) {
    final on = widget.forms.toSet();
    on.contains(form) ? on.remove(form) : on.add(form);
    _put(_order, on);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    var at = 0;
    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      onReorderItem: _move,
      children: [
        for (final (k, form) in _order.indexed)
          OrderRow(
            key: ValueKey('form-$form'),
            id: form,
            index: k,
            name: widget.forms.contains(form) ? '${s.number('${++at}')}. ${s.form(form)}' : s.form(form),
            on: widget.forms.contains(form),
            onTap: () => _toggle(form),
          ),
      ],
    );
  }
}
