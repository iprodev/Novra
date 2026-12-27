// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// How many beginnings there may be, and packets of one.
const firstsMost = 4;
const packetsMost = 3;

/// The user's own of what goes ahead of the ways over UDP: for a filter that tells a flow by
/// its first packets. They hold on every network, in the place of what a server gives.
class FirstsScreen extends StatelessWidget {
  const FirstsScreen({super.key, required this.state});

  final AppState state;

  Future<void> _edit(BuildContext context, int at) async {
    final now = state.firsts;
    final made = await Navigator.of(context).push(MaterialPageRoute<List<Beginning>>(builder: (_) => BeginningScreen(state: state, list: now, at: at)));
    if (made == null) return;
    try {
      await state.setFirsts(made);
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ControlError ? e.message : '$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final list = state.firsts;
        return SubScreen(
          title: s.firstsTitle,
          children: [
            Text(s.firstsBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            Group(
              children: [
                for (final (i, b) in list.indexed)
                  GroupTile(
                    key: ValueKey('first-$i'),
                    title: b.name,
                    subtitle: s.firstsPackets(b.packets.length),
                    onTap: () => _edit(context, i),
                  ),
                if (list.isEmpty) GroupTile(title: s.firstsFromServer),
                if (list.length < firstsMost)
                  GroupTile(
                    key: const ValueKey('first-add'),
                    title: s.firstsAdd,
                    leading: const Icon(Icons.add),
                    chevron: false,
                    onTap: () => _edit(context, list.length),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(s.firstsTurns, style: theme.textTheme.bodySmall),
          ],
        );
      },
    );
  }
}

/// One of them: its name and packets. What is wrong with a text is said as it is written, with
/// where that is. It gives back the whole list with it, or without it.
class BeginningScreen extends StatefulWidget {
  const BeginningScreen({super.key, required this.state, required this.list, required this.at});

  final AppState state;
  final List<Beginning> list;

  /// Its place in [list]; past the last for a new one.
  final int at;

  @override
  State<BeginningScreen> createState() => _BeginningScreenState();
}

class _BeginningScreenState extends State<BeginningScreen> {
  final _name = TextEditingController();
  final _packets = <TextEditingController>[];
  BeginningWrong? _wrong;
  Timer? _soon;

  // What was asked about last: an answer to what was asked before it is late.
  int _asked = 0;

  bool get _new => widget.at >= widget.list.length;

  @override
  void initState() {
    super.initState();
    if (!_new) _name.text = widget.list[widget.at].name;
    for (final p in _new ? const [''] : widget.list[widget.at].packets) {
      _packets.add(TextEditingController(text: p));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_new && _name.text.isEmpty && _asked == 0) _name.text = _called(S.of(context));
  }

  // A name that none of the others has.
  String _called(S s) {
    for (var n = widget.at + 1;; n++) {
      final name = s.firstsOne(s.number('$n'));
      if (!widget.list.any((b) => b.name == name)) return name;
    }
  }

  @override
  void dispose() {
    _soon?.cancel();
    _name.dispose();
    for (final p in _packets) {
      p.dispose();
    }
    super.dispose();
  }

  // The list as it would be, a packet left empty behind the others being none.
  List<Beginning> get _made {
    final packets = [for (final p in _packets) p.text.trim()];
    while (packets.length > 1 && packets.last.isEmpty) {
      packets.removeLast();
    }
    final made = [...widget.list];
    final one = Beginning(_name.text.trim(), packets);
    _new ? made.add(one) : made[widget.at] = one;
    return made;
  }

  void _changed() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 300), () => unawaited(_check()));
  }

  // Whether it is right; what is wrong with it is shown.
  Future<bool> _check() async {
    _soon?.cancel();
    final asked = ++_asked;
    final BeginningWrong? wrong;
    try {
      wrong = await widget.state.wrongFirsts(_made);
    } on ControlError catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return false;
    }
    if (mounted && asked == _asked) setState(() => _wrong = wrong);
    return wrong == null;
  }

  Future<void> _save() async {
    final made = _made;
    if (await _check() && mounted) Navigator.of(context).pop(made);
  }

  // What is wrong with the packet at i, or, at -1, with what is about none.
  String? _said(S s, int i) {
    final w = _wrong;
    if (w == null || w.packet != i + 1) return null;
    return s.firstsWrong(w);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return SubScreen(
      title: _new ? s.firstsAdd : widget.list[widget.at].name,
      actions: [
        if (!_new)
          IconButton(
            key: const ValueKey('first-delete'),
            tooltip: s.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => Navigator.of(context).pop([...widget.list]..removeAt(widget.at)),
          ),
        TextButton(key: const ValueKey('first-save'), onPressed: _wrong != null ? null : _save, child: Text(s.save)),
      ],
      children: [
        TextField(
          key: const ValueKey('first-name'),
          controller: _name,
          onChanged: (_) => _changed(),
          decoration: InputDecoration(labelText: s.firstsName, helperText: s.firstsNameBody, helperMaxLines: 3, errorText: _said(s, -1), errorMaxLines: 4, border: const OutlineInputBorder()),
        ),
        for (final (i, p) in _packets.indexed) ...[
          const SizedBox(height: 16),
          TextField(
            key: ValueKey('first-packet-$i'),
            controller: p,
            onChanged: (_) => _changed(),
            minLines: 2,
            maxLines: 8,
            keyboardType: TextInputType.multiline,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: s.firstsPacket(s.number('${i + 1}')),
              hintText: i == 0 ? '<b 0d0a0d0a><t><r 24>' : null,
              hintTextDirection: TextDirection.ltr,
              errorText: _said(s, i),
              errorMaxLines: 4,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            if (_packets.length < packetsMost)
              TextButton.icon(
                key: const ValueKey('first-packet-add'),
                icon: const Icon(Icons.add, size: 20),
                label: Text(s.firstsAddPacket),
                onPressed: () => setState(() => _packets.add(TextEditingController())),
              ),
            if (_packets.length > 1)
              TextButton.icon(
                key: const ValueKey('first-packet-drop'),
                icon: const Icon(Icons.remove, size: 20),
                label: Text(s.firstsDropPacket(s.number('${_packets.length}'))),
                onPressed: () {
                  setState(() => _packets.removeLast().dispose());
                  _changed();
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(s.firstsLanguage, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(s.firstsLanguageBody, style: theme.textTheme.bodySmall),
        const SizedBox(height: 10),
        for (final (text, what) in s.firstsParts)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SizedBox(width: 120, child: Text(text, textDirection: TextDirection.ltr, textAlign: TextAlign.start, style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'))),
                const SizedBox(width: 12),
                Expanded(child: Text(what, style: theme.textTheme.bodySmall)),
              ],
            ),
          ),
      ],
    );
  }
}
