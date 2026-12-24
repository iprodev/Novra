// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'rules.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// What holds of the ways through a CDN of the profiles that have them, by
/// the profile's id: asked for when it is shown, and again when the
/// profiles, the settings or the connection change. Of an engine that does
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
      if (!AppState.hasCdnWay(p)) continue;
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

/// How the ways through a CDN begin where the network stops them by their
/// name: the names shown in the server's place, how far such a message
/// goes, and the forms of the first message in the order they are tried.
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

  Future<void> _set({List<String>? names, int? ttl, List<String>? forms}) async {
    try {
      await widget.state.setCdn(names: names, ttl: ttl, forms: forms);
    } catch (e) {
      if (mounted) _say(e is ControlError ? e.message : '$e');
    }
  }

  Future<void> _editNames(List<String> names) async {
    final s = S.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => _EditDialog(
        title: s.cdnNames,
        help: s.cdnNamesBody,
        text: names.join('\n'),
        wrong: (text) {
          for (final name in _names(text)) {
            if (!isSite(name) || !name.contains('.') || name.length > 253) return s.cdnBadName(name);
          }
          return null;
        },
      ),
    );
    if (text != null) await _set(names: _names(text));
  }

  Future<void> _editTtl(int ttl) async {
    final s = S.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => _EditDialog(
        title: s.cdnTtl,
        help: s.cdnTtlBody,
        text: ttl > 0 ? '$ttl' : '',
        number: true,
        wrong: (text) {
          final n = _number(text);
          return n == null || n > 64 ? s.cdnTtlBody : null;
        },
      ),
    );
    if (text != null) await _set(ttl: _number(text));
  }

  /// The names in a text, each once, as the engine writes them; an address
  /// pasted whole gives its name.
  static List<String> _names(String text) {
    final names = <String>[];
    for (final part in text.split(RegExp(r'[\s,،;]+'))) {
      final name = part.toLowerCase().replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'[/?#].*$'), '');
      if (name.isNotEmpty && !names.contains(name)) names.add(name);
    }
    return names;
  }

  /// The number in a text, in the digits of any of the languages: 0 for
  /// none, null for what is no number.
  static int? _number(String text) {
    final out = StringBuffer();
    for (final unit in text.trim().codeUnits) {
      final from = [0x06f0, 0x0660].where((zero) => unit >= zero && unit < zero + 10).firstOrNull;
      out.writeCharCode(from == null ? unit : unit - from + 0x30);
    }
    final digits = out.toString();
    if (digits.isEmpty) return 0;
    return RegExp(r'^\d{1,4}$').hasMatch(digits) ? int.parse(digits) : null;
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
                onTap: () => _editTtl(ttl),
              ),
              if (state.cdnTtl > 0) back('cdn-ttl-auto', () => _set(ttl: 0)),
            ],
          ),
          const SizedBox(height: 24),
        ] else
          note(s.cdnNoDecoys, icon: Icons.info_outline),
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

/// Asks for a setting's text: names, one on each line, or a number. What is
/// wrong with it is said here, and it is not given until it is right.
class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.title, required this.help, required this.text, required this.wrong, this.number = false});

  final String title;
  final String help;
  final String text;
  final String? Function(String text) wrong;
  final bool number;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _field = TextEditingController(text: widget.text);
  String? _wrong;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final wrong = widget.wrong(_field.text);
    if (wrong == null) {
      Navigator.of(context).pop(_field.text);
    } else {
      setState(() => _wrong = wrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.help, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            TextField(
              controller: _field,
              autofocus: true,
              minLines: widget.number ? 1 : 3,
              maxLines: widget.number ? 1 : 6,
              keyboardType: widget.number ? TextInputType.number : TextInputType.multiline,
              textDirection: TextDirection.ltr,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(errorText: _wrong, errorMaxLines: 3, border: const OutlineInputBorder()),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        FilledButton(key: const ValueKey('edit-save'), onPressed: _save, child: Text(s.save)),
      ],
    );
  }
}
