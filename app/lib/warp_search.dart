// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'cdn.dart';
import 'control.dart';
import 'models.dart';
import 'rules.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// Where WARP is looked for, and what a connection to it shows: the lists
/// the engine goes through until a way carries. Each comes with the app, and
/// the user's own takes its place until it is taken back; no server or panel
/// has a part in it.
class WarpSearchScreen extends StatefulWidget {
  const WarpSearchScreen({super.key, required this.state});

  final AppState state;

  @override
  State<WarpSearchScreen> createState() => _WarpSearchScreenState();
}

class _WarpSearchScreenState extends State<WarpSearchScreen> {
  WarpNow _now = const WarpNow();

  /// The settings it was asked with: an answer to what was asked before
  /// they changed is late, and left.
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
    // The settings are another object once the engine has taken them.
    final about = (widget.state.settings, widget.state.status.state);
    if (about == _asked) return;
    _asked = about;
    unawaited(_ask(about));
  }

  Future<void> _ask(Object about) async {
    try {
      final now = await widget.state.warpNow();
      if (mounted && _asked == about) setState(() => _now = now);
    } catch (_) {
      // An engine from before it was asked for this, or one that is gone:
      // the user's own are still shown and set.
    }
  }

  Future<void> _set(String list, List<String> own) async {
    try {
      await widget.state.setWarp(list, own);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ControlError ? e.message : '$e')));
    }
  }

  /// What holds of a list: the user's own, else what the engine says.
  List<String> _list(String list) {
    final own = widget.state.warpOwn(list);
    return own.isNotEmpty ? own : _now.lists[list] ?? const [];
  }

  Future<void> _edit(String list, String title, String help) async {
    final s = S.of(context);
    final ports = list.endsWith('.ports');
    final text = await showDialog<String>(
      context: context,
      builder: (context) => EditDialog(
        title: title,
        help: help,
        text: _list(list).join(ports ? ', ' : '\n'),
        single: list == 'fill',
        wrong: (text) {
          final bad = _read(list, text).where((word) => !_good(list, word)).firstOrNull;
          return bad == null ? null : (list == 'names' ? s.cdnBadName(bad) : s.warpBad(bad));
        },
      ),
    );
    if (text == null) return;
    final typed = _read(list, text);
    // Left as it was, it stays what comes with the app, which may change.
    if (typed.join(' ') != _list(list).join(' ')) await _set(list, typed);
  }

  static List<String> _read(String list, String text) => list == 'names' ? namesIn(text) : wordsIn(text);

  /// Whether a word can stand in a list, as the engine takes it.
  static bool _good(String list, String word) => switch (list.split('.').last) {
        'names' => isShownName(word),
        'addresses' => isAddress(word) || isCdnAddress(word),
        'ports' => (int.tryParse(word) ?? 0) > 0 && int.parse(word) <= 65535,
        'resolvers' => isAddress(word) && !word.contains('/'),
        'api' => switch (word.split('@')) {
            [final name] => isShownName(name),
            [final name, final at] => isShownName(name) && isAddress(at) && !at.contains('/'),
            _ => false,
          },
        _ => switch (Uri.tryParse(word)) {
            final url? => (url.scheme == 'http' || url.scheme == 'https') && url.host.isNotEmpty && !url.hasQuery && !url.hasFragment && url.userInfo.isEmpty,
            null => false,
          },
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.state, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);

    // A list, and where it comes from; and under it, where it is the user's
    // own, the way back.
    List<Widget> rows(String list, String title, String help) {
      final words = _list(list);
      final own = widget.state.warpOwn(list).isNotEmpty;
      // Of a long list its beginning, and how many there are.
      final few = list.endsWith('.ports') ? 5 : (list == 'api' ? 1 : 2);
      return [
        GroupTile(
          key: ValueKey('warp-$list'),
          title: title,
          subtitle: [
            if (words.isNotEmpty) '\u2066${[...words.take(few), if (words.length > few) '…'].join('  ·  ')}\u2069',
            [s.cdnFrom(own ? 'user' : 'initial'), if (words.length > few) '(${s.number('${words.length}')})'].join(' '),
          ].join('\n'),
          onTap: () => _edit(list, title, help),
        ),
        if (own)
          GroupTile(
            key: ValueKey('warp-$list-auto'),
            title: s.cdnAutomatic,
            leading: const Icon(Icons.undo),
            chevron: false,
            onTap: () => _set(list, const []),
          ),
      ];
    }

    List<Widget> places(String tunnel) => [
          ...rows('$tunnel.addresses', s.warpAddresses, s.warpAddressesBody),
          ...rows('$tunnel.ports', s.warpPorts, s.warpPortsBody),
        ];

    return SubScreen(
      title: s.warpSearchTitle,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
          child: Text(s.warpSearchBody, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
        Group(heading: s.stage('warp-masque'), children: places('http3')),
        const SizedBox(height: 24),
        Group(heading: s.stage('warp-masque-h2'), children: [...rows('names', s.cdnNames, s.cdnNamesBody), ...places('http2')]),
        const SizedBox(height: 24),
        Group(heading: s.stage('warp-wg'), children: places('wireguard')),
        const SizedBox(height: 24),
        Group(
          heading: s.warpInside,
          children: [
            ...rows('fill', s.warpFill, s.warpFillBody),
            ...rows('resolvers', s.warpResolvers, s.warpResolversBody),
          ],
        ),
        const SizedBox(height: 24),
        Group(heading: s.warpDevice, children: rows('api', s.warpApi, s.warpApiBody)),
        const SizedBox(height: 24),
      ],
    );
  }
}
