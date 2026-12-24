// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'cdn_start.dart';
import 'control.dart';
import 'models.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// The user's own addresses of a CDN that work on their network (clean
/// IPs), which every way through a CDN tries first; and a search for
/// more, from the network the phone is on, for a server's CDN way.
class CdnScreen extends StatefulWidget {
  const CdnScreen({super.key, required this.state, this.profile});

  final AppState state;

  /// The profile to search for, if one was chosen.
  final String? profile;

  @override
  State<CdnScreen> createState() => _CdnScreenState();
}

class _CdnScreenState extends State<CdnScreen> {
  final _ranges = TextEditingController();
  String? _profile;

  /// Why the search did not start, if it did not.
  String? _refused;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  @override
  void dispose() {
    _ranges.dispose();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _set(List<String> addresses) async {
    try {
      await widget.state.setCdnAddresses(addresses);
    } catch (e) {
      if (mounted) _say(e is ControlError ? e.message : '$e');
    }
  }

  Future<void> _add() async {
    final s = S.of(context);
    final text = await showDialog<String>(context: context, builder: (context) => const _AddDialog());
    if (text == null || !mounted) return;
    final have = widget.state.cdnAddresses;
    final added = <String>[];
    for (final a in text.split(RegExp(r'[\s,،;]+'))) {
      final address = a.trim();
      if (address.isEmpty) continue;
      if (!isCdnAddress(address)) {
        _say(s.cdnBad(address));
        return;
      }
      if (!have.contains(address) && !added.contains(address)) added.add(address);
    }
    if (added.isEmpty) return;
    await _set([...have, ...added]);
  }

  Future<void> _search(String profile) async {
    setState(() => _refused = null);
    final ranges = [for (final r in _ranges.text.split(RegExp(r'[\s,،;]+'))) if (r.trim().isNotEmpty) r.trim()];
    try {
      await widget.state.searchCdn(profile, ranges: ranges);
    } on ControlError catch (e) {
      if (mounted) setState(() => _refused = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final state = widget.state;
    Widget note(String text, {Color? color}) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
          child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: color ?? theme.colorScheme.onSurfaceVariant)),
        );
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final addresses = state.cdnAddresses;
        final ways = [for (final p in state.profiles) if (AppState.hasCdnWay(p)) p];
        final chosen = ways.where((p) => p.id == _profile).firstOrNull ??
            ways.where((p) => p.id == state.chosen).firstOrNull ??
            ways.firstOrNull;
        final search = state.cdnSearch;
        final mine = search != null && chosen != null && search.profile == chosen.id ? search : null;
        final running = search?.running ?? false;
        final found = mine?.found ?? const <FoundAddress>[];
        return SubScreen(
          title: s.cdnTitle,
          children: [
            note(s.cdnBody),
            Group(
              heading: s.cdnYours,
              children: [
                if (addresses.isEmpty) note(s.cdnNoneYet),
                for (final a in addresses)
                  GroupTile(
                    key: ValueKey('clean $a'),
                    title: a,
                    titleDirection: TextDirection.ltr,
                    chevron: false,
                    trailing: IconButton(
                      tooltip: s.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _set([for (final o in addresses) if (o != a) o]),
                    ),
                  ),
                GroupTile(
                  key: const ValueKey('clean-add'),
                  title: s.cdnAdd,
                  leading: const Icon(Icons.add),
                  chevron: false,
                  onTap: _add,
                ),
              ],
            ),
            CdnNowBuilder(
              state: state,
              builder: (context, now) {
                // What the server gives for this network, its panel's.
                final given = {for (final sv in now[chosen?.id]?.servers ?? const <CdnServer>[]) ...sv.clean};
                if (given.isEmpty) return const SizedBox(height: 24);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Group(
                    heading: s.cdnFrom('panel'),
                    children: [
                      note(s.cdnGiven),
                      for (final a in given)
                        GroupTile(key: ValueKey('given $a'), title: a, titleDirection: TextDirection.ltr, chevron: false),
                    ],
                  ),
                );
              },
            ),
            Group(
              heading: s.cdnFind,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(s.cdnFindBody, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 16),
                      if (chosen == null)
                        Text(s.cdnNoWay, style: theme.textTheme.bodyMedium)
                      else ...[
                        if (ways.length > 1) ...[
                          DropdownButtonFormField<String>(
                            key: const ValueKey('clean-server'),
                            initialValue: chosen.id,
                            decoration: InputDecoration(labelText: s.cdnServer, border: const OutlineInputBorder()),
                            items: [for (final p in ways) DropdownMenuItem(value: p.id, child: Text(p.shown, overflow: TextOverflow.ellipsis))],
                            onChanged: running ? null : (id) => setState(() => _profile = id),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          key: const ValueKey('clean-ranges'),
                          controller: _ranges,
                          enabled: !running,
                          minLines: 1,
                          maxLines: 3,
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: s.cdnRanges,
                            hintText: s.cdnRangesHint,
                            hintMaxLines: 2,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (mine != null && running) ...[
                          LinearProgressIndicator(value: mine.total > 0 ? mine.done / mine.total : null),
                          const SizedBox(height: 8),
                          Text(
                            mine.state == 'checking' ? s.cdnChecking(mine.done, mine.total) : s.searchProgress(mine.done, mine.total, found.length),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (mine != null && mine.state == 'done') note(s.cdnAdded(found.length), color: theme.colorScheme.primary),
                        if (mine != null && mine.state == 'failed') note(s.cdnNoneFound, color: theme.colorScheme.error),
                        if (mine != null && mine.state == 'cancelled') note(s.searchStopped),
                        if (_refused != null) note(_refused!, color: theme.colorScheme.error),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: running
                              ? OutlinedButton.icon(
                                  key: const ValueKey('clean-stop'),
                                  onPressed: () => state.stopCdnSearch().catchError((Object _) {}),
                                  icon: const Icon(Icons.stop),
                                  label: Text(s.stop),
                                )
                              : FilledButton.icon(
                                  key: const ValueKey('clean-search'),
                                  onPressed: () => _search(chosen.id),
                                  icon: const Icon(Icons.travel_explore),
                                  label: Text(s.cdnStart),
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
                for (final f in found.take(10))
                  GroupTile(
                    key: ValueKey('found ${f.address}'),
                    title: f.address,
                    titleDirection: TextDirection.ltr,
                    chevron: false,
                    leading: Icon(
                      f.works ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: f.works ? theme.colorScheme.primary : theme.colorScheme.outline,
                      semanticLabel: f.works ? s.cdnWorks : null,
                    ),
                    value: f.rttMs > 0 ? s.millis(f.rttMs) : null,
                  ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

/// Whether text is an address of a CDN as the engine takes one: an IP
/// alone, or with a port.
bool isCdnAddress(String text) {
  var host = text;
  var port = '';
  final bracket = RegExp(r'^\[([^\]]+)\]:(\d+)$').firstMatch(text);
  if (bracket != null) {
    host = bracket.group(1)!;
    port = bracket.group(2)!;
  } else if (':'.allMatches(text).length == 1) {
    final at = text.lastIndexOf(':');
    host = text.substring(0, at);
    port = text.substring(at + 1);
  }
  if (port.isNotEmpty) {
    final n = int.tryParse(port);
    if (n == null || n < 1 || n > 65535) return false;
  }
  return InternetAddress.tryParse(host) != null;
}

/// Asks for addresses to add, several with spaces between.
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
      title: Text(s.cdnAdd),
      content: TextField(
        controller: _field,
        autofocus: true,
        minLines: 1,
        maxLines: 4,
        keyboardType: TextInputType.url,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(hintText: s.cdnAddHint, hintMaxLines: 3, border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(_field.text), child: Text(s.add)),
      ],
    );
  }
}
