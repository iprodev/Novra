// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'state.dart';
import 'strings.dart';

/// The settings of every profile that runs over DNS: the user's own
/// resolvers, beside each profile's or instead of them, the type of record
/// answers come in, the resolvers left out; and, while connected over DNS,
/// how each resolver fares, where one can be left out or let back in, and
/// the profile's server, where it is asked itself beside them.
class DnsScreen extends StatefulWidget {
  const DnsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<DnsScreen> createState() => _DnsScreenState();
}

class _DnsScreenState extends State<DnsScreen> {
  /// How often the resolvers' health is asked for while the screen shows.
  static const healthEvery = Duration(seconds: 3);

  Timer? _timer;
  List<ResolverHealth> _health = const [];

  @override
  void initState() {
    super.initState();
    _ask();
    _timer = Timer.periodic(healthEvery, (_) => _ask());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _ask() async {
    if (widget.state.status.state != EngineState.connected) {
      if (_health.isNotEmpty && mounted) setState(() => _health = const []);
      return;
    }
    try {
      final health = await widget.state.resolverHealth();
      if (mounted) setState(() => _health = health);
    } catch (_) {
      // Asked again in a moment.
    }
  }

  /// Changes the settings, and says what the engine refused them with.
  Future<void> _set({List<String>? resolvers, String? mode, String? record, List<String>? off}) async {
    try {
      await widget.state.setDns(resolvers: resolvers, mode: mode, record: record, off: off);
      unawaited(_ask());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ControlError ? e.message : '$e')));
    }
  }

  Future<void> _add() async {
    final text = await showDialog<String>(context: context, builder: (context) => const _AddDialog());
    if (text == null) return;
    final have = widget.state.dnsResolvers;
    final added = <String>[];
    for (final r in text.split(RegExp(r'[\s,،;]+'))) {
      final resolver = r.trim();
      if (resolver.isNotEmpty && !have.contains(resolver) && !added.contains(resolver)) added.add(resolver);
    }
    if (added.isEmpty) return;
    await _set(resolvers: [...have, ...added]);
  }

  /// Leaves a resolver out, or lets it back in; the last one in use of a
  /// chain stays.
  Future<void> _use(ResolverHealth r, bool use) async {
    final off = widget.state.dnsOff;
    if (use) {
      await _set(off: [for (final o in off) if (!_same(o, r.address)) o]);
      return;
    }
    final inUse = _health.where((h) => h.chain == r.chain && !h.off && !h.itself).length;
    if (inUse <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).dnsLastOne)));
      return;
    }
    await _set(off: [...off, r.address]);
  }

  /// Whether two ways of writing a resolver are one: the engine writes a
  /// resolver over UDP with its port.
  static bool _same(String a, String b) => a == b || '$a:53' == b || a == '$b:53';

  /// The minutes until a time in Unix seconds, at least one.
  static int _minutesLeft(int until) {
    final left = DateTime.fromMillisecondsSinceEpoch(until * 1000).difference(DateTime.now());
    return left.inSeconds <= 0 ? 1 : (left.inSeconds + 59) ~/ 60;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final state = widget.state;
    Widget heading(String text) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 4),
          child: Text(text, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
        );
    Widget note(String text) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 4),
          child: Text(text, style: theme.textTheme.bodySmall),
        );
    // An address reads left to right, and stands where the language's
    // lines start.
    Widget address(String text) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(text, textDirection: TextDirection.ltr, maxLines: 2, overflow: TextOverflow.ellipsis),
        );
    return Scaffold(
      appBar: AppBar(title: Text(s.dnsTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final resolvers = state.dnsResolvers;
            final off = state.dnsOff;
            final record = state.dnsRecord;
            final connected = state.status.state == EngineState.connected;
            return ListView(
              children: [
                note(s.dnsBody),
                heading(s.dnsYours),
                if (resolvers.isEmpty) note(s.dnsNoneYet),
                for (final r in resolvers)
                  ListTile(
                    key: ValueKey('resolver $r'),
                    contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 0, 8, 0),
                    title: address(r),
                    trailing: IconButton(
                      tooltip: s.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _set(resolvers: [for (final o in resolvers) if (o != r) o]),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: Text(s.dnsAdd)),
                  ),
                ),
                if (resolvers.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: 'add', label: Text(s.dnsModeAdd)),
                        ButtonSegment(value: 'replace', label: Text(s.dnsModeReplace)),
                      ],
                      selected: {state.dnsMode},
                      onSelectionChanged: (chosen) => _set(mode: chosen.first),
                    ),
                  ),
                  note(state.dnsMode == 'replace' ? s.dnsModeReplaceBody : s.dnsModeAddBody),
                ],
                heading(s.dnsRecord),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [
                      for (final r in const ['auto', 'txt', 'aaaa', 'a']) ButtonSegment(value: r, label: Text(s.dnsRecordName(r))),
                    ],
                    selected: {record},
                    onSelectionChanged: (chosen) => _set(record: chosen.first),
                  ),
                ),
                note(s.dnsRecordBody(record)),
                if (off.isNotEmpty) ...[
                  heading(s.dnsLeftOut),
                  for (final r in off)
                    ListTile(
                      key: ValueKey('off $r'),
                      contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 0, 8, 0),
                      title: address(r),
                      trailing: IconButton(
                        tooltip: s.dnsLetBackIn,
                        icon: const Icon(Icons.undo),
                        onPressed: () => _set(off: [for (final o in off) if (o != r) o]),
                      ),
                    ),
                ],
                note(s.dnsAtOnce),
                heading(s.dnsHealth),
                if (!connected || _health.isEmpty) note(s.dnsHealthNone),
                if (connected)
                  for (final r in _health.where((r) => r.itself))
                    ListTile(
                      key: ValueKey('health ${r.chain} itself'),
                      contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 0),
                      leading: Icon(
                        r.alive ? Icons.check_circle_outline : Icons.pause_circle_outline,
                        color: r.alive ? theme.colorScheme.primary : theme.colorScheme.outline,
                      ),
                      title: Text(s.dnsItself),
                      subtitle: Text(
                        r.alive ? s.dnsItselfLine(r.over, r.rttMs, (r.share * 100).round()) : s.dnsItselfSilent,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                if (connected)
                  for (final r in _health.where((r) => !r.itself))
                    SwitchListTile(
                      key: ValueKey('health ${r.chain} ${r.address}'),
                      contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 0),
                      secondary: Icon(
                        r.off
                            ? Icons.block
                            : r.alive
                                ? Icons.check_circle_outline
                                : Icons.pause_circle_outline,
                        color: r.off || !r.alive ? theme.colorScheme.outline : theme.colorScheme.primary,
                      ),
                      title: address(r.address),
                      subtitle: Text(
                        r.off
                            ? s.dnsLeftOut
                            : [
                                s.dnsLine(r.record, r.rttMs, (r.loss * 100).round(), (r.share * 100).round()),
                                if (s.serviceName(r.service) != r.service) s.dnsService(s.serviceName(r.service)),
                                if (r.banned)
                                  s.dnsBanned(_minutesLeft(r.bannedUntil))
                                else if (!r.alive)
                                  s.dnsResting,
                              ].join('\n'),
                        style: theme.textTheme.bodySmall,
                      ),
                      value: !r.off,
                      onChanged: (use) => _use(r, use),
                    ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Asks for resolvers to add, several with spaces between.
class _AddDialog extends StatefulWidget {
  const _AddDialog();

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.dnsAdd),
      content: TextField(
        controller: _field,
        autofocus: true,
        minLines: 1,
        maxLines: 4,
        keyboardType: TextInputType.url,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(hintText: s.dnsAddHint, hintMaxLines: 3, border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(_field.text), child: Text(s.add)),
      ],
    );
  }
}
