// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'state.dart';
import 'strings.dart';

/// The profiles: which one is used, and how to get one.
class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final empty = state.profiles.isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(s.profiles)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: empty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.noProfilesTitle, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(s.noProfilesBody, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: state.profiles.length,
                      separatorBuilder: (_, _) => const Divider(indent: 24, endIndent: 24),
                      itemBuilder: (context, i) => _ProfileTile(state: state, profile: state.profiles[i]),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: () => showImportDialog(context, state),
                    child: Text(s.pasteLink),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: () => showWarpDialog(context, state), child: Text(s.makeWarp)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.state, required this.profile});

  final AppState state;
  final ProfileSummary profile;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final chosen = state.chosen == profile.id;
    final inUse = state.status.state.busy && state.status.profile == profile.id;
    // What a profile tries: the top of each of its chains, in order.
    final tries = [
      for (final chain in profile.chains)
        if (chain.isNotEmpty) s.stage(chain.first),
    ];
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
      leading: Icon(
        chosen ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: chosen ? theme.colorScheme.primary : theme.colorScheme.outline,
      ),
      title: Text(profile.name.isEmpty ? profile.id : profile.name, style: theme.textTheme.titleMedium),
      // The ways are tried in this order, so they are listed in it.
      subtitle: Text(
        [if (inUse) s.used, if (tries.length > 1) '${s.tries}:', ...tries].join('\n'),
        style: theme.textTheme.bodySmall,
      ),
      onTap: () => state.choose(profile.id),
      trailing: PopupMenuButton<String>(
        onSelected: (action) async {
          final messenger = ScaffoldMessenger.of(context);
          if (action == 'copy') {
            final link = await state.linkOf(profile.id);
            await Clipboard.setData(ClipboardData(text: link));
            messenger.showSnackBar(SnackBar(content: Text('${s.linkCopied}. ${s.linkIsSecret}')));
          } else if (action == 'delete' && context.mounted) {
            final sure = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                content: Text(s.deleteQuestion(profile.name.isEmpty ? profile.id : profile.name)),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
                  TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.delete)),
                ],
              ),
            );
            if (sure == true) await state.delete(profile.id);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(value: 'copy', child: Text(s.copyLink)),
          PopupMenuItem(value: 'delete', enabled: !inUse, child: Text(s.delete)),
        ],
      ),
    );
  }
}

/// Asks for a link and stores its profile. The clipboard's link, if it
/// holds one, is offered.
Future<void> showImportDialog(BuildContext context, AppState state, {String? link}) async {
  var initial = link ?? '';
  if (initial.isEmpty) {
    final clip = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
    if (clip.startsWith('novra://')) initial = clip;
  }
  if (!context.mounted) return;
  await showDialog<void>(context: context, builder: (context) => _ImportDialog(state: state, initial: initial));
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({required this.state, required this.initial});

  final AppState state;
  final String initial;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  late final _text = TextEditingController(text: widget.initial);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final s = S.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final added = await widget.state.importLink(_text.text.trim());
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(s.added(added.name.isEmpty ? added.id : added.name))));
    } on ControlError catch (e) {
      setState(() {
        _busy = false;
        _error = e.code == ControlError.invalid ? s.badLink : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.pasteLink),
      content: TextField(
        controller: _text,
        autofocus: widget.initial.isEmpty,
        textDirection: TextDirection.ltr,
        minLines: 3,
        maxLines: 6,
        style: Theme.of(context).textTheme.bodySmall,
        decoration: InputDecoration(hintText: s.linkHint, errorText: _error, errorMaxLines: 4, border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(s.cancel)),
        TextButton(onPressed: _busy ? null : _add, child: Text(s.add)),
      ],
    );
  }
}

/// Says what making a WARP profile means, and makes one.
Future<void> showWarpDialog(BuildContext context, AppState state) =>
    showDialog<void>(context: context, barrierDismissible: false, builder: (context) => _WarpDialog(state: state));

class _WarpDialog extends StatefulWidget {
  const _WarpDialog({required this.state});

  final AppState state;

  @override
  State<_WarpDialog> createState() => _WarpDialogState();
}

class _WarpDialogState extends State<_WarpDialog> {
  String? _error;
  bool _busy = false;

  Future<void> _make() async {
    final s = S.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final made = await widget.state.makeWarp();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(s.added(made.name))));
    } on ControlError catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(s.warpTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.warpBody, style: theme.textTheme.bodyMedium),
          if (_busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(s.makingWarp, style: theme.textTheme.bodySmall),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(s.somethingWrong, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.error)),
            Text(_error!, textDirection: TextDirection.ltr, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(s.cancel)),
        TextButton(onPressed: _busy ? null : _make, child: Text(s.make)),
      ],
    );
  }
}
