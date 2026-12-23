// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import 'cdn.dart';
import 'control.dart';
import 'dns.dart';
import 'models.dart';
import 'platform.dart';
import 'state.dart';
import 'strings.dart';
import 'subscription.dart';
import 'theme.dart';
import 'ui.dart';

/// The servers: those added by hand, and those of each subscription in a
/// group of their own with what the page says of the account; which one
/// the ring connects with, how long each takes, and how to add one.
class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final empty = state.profiles.isEmpty;
        final local = state.localProfiles;
        final groups = state.subscriptionGroups;
        final pinging = state.pinging.isNotEmpty;
        final timedOut = state.timedOut;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.servers),
            actions: [
              if (!empty)
                IconButton(
                  tooltip: s.pingAll,
                  onPressed: pinging ? null : () => _pingAll(context),
                  icon: pinging
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.network_check),
                ),
              if (!empty)
                PopupMenuButton<String>(
                  tooltip: s.more,
                  onSelected: (action) async {
                    final messenger = ScaffoldMessenger.of(context);
                    switch (action) {
                      case 'added' || 'name' || 'ping':
                        await state.setSortBy(action);
                      case 'update':
                        final changed = await state.updateSubscriptions();
                        messenger.showSnackBar(SnackBar(content: Text(changed > 0 ? s.subscriptionChanged : s.subscriptionSame)));
                      case 'timed-out':
                        if (context.mounted) await _deleteTimedOut(context);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(enabled: false, height: 32, child: Text(s.sortBy, style: theme.textTheme.labelMedium)),
                    for (final (by, label) in [('added', s.sortAdded), ('name', s.sortName), ('ping', s.sortPing)])
                      CheckedPopupMenuItem(value: by, checked: state.sortBy == by, child: Text(label)),
                    const PopupMenuDivider(),
                    if (groups.isNotEmpty) PopupMenuItem(value: 'update', child: Text(s.updateSubscriptions)),
                    PopupMenuItem(value: 'timed-out', enabled: timedOut.isNotEmpty, child: Text(s.deleteTimedOut)),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: empty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.noProfilesTitle, style: theme.textTheme.headlineSmall),
                              const SizedBox(height: 8),
                              Text(s.noProfilesBody, style: theme.textTheme.bodyMedium),
                            ],
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                          children: [
                            if (local.isNotEmpty) ...[
                              _LocalGroup(state: state, profiles: local),
                              const SizedBox(height: 16),
                            ],
                            for (final group in groups) ...[
                              _SubscriptionCard(state: state, group: group),
                              const SizedBox(height: 16),
                            ],
                            Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 0),
                              child: Text(s.serversHint, style: theme.textTheme.bodySmall),
                            ),
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: FilledButton.icon(
                    onPressed: () => showAddSheet(context, state),
                    icon: const Icon(Icons.add),
                    label: Text(s.addServer),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pingAll(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.ping();
    } on ControlError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (state.timedOut.isNotEmpty && context.mounted) await _deleteTimedOut(context);
  }

  /// Offers to delete the servers the last ping found no answer through.
  Future<void> _deleteTimedOut(BuildContext context) async {
    final ids = state.timedOut;
    if (ids.isEmpty) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) {
        final s = S.of(context);
        return AlertDialog(
          content: Text(s.deleteTimedOutQuestion(ids.length)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.delete)),
          ],
        );
      },
    );
    if (sure == true) await state.deleteProfiles(ids);
  }
}

/// The servers added by hand: a link, a QR code, a WARP.
class _LocalGroup extends StatelessWidget {
  const _LocalGroup({required this.state, required this.profiles});

  final AppState state;
  final List<ProfileSummary> profiles;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final open = !state.closed.contains('');
    return Group(
      children: [
        _GroupHead(
          title: s.localProfiles,
          line: s.serversCount(profiles.length),
          open: open,
          onTap: () => state.toggleGroup(''),
        ),
        if (open) for (final p in profiles) _ProfileTile(state: state, profile: p),
      ],
    );
  }
}

/// A subscription: its name, whose account it is, and what is left of it
/// and until when; its servers, each by the name the panel gives it, which
/// a tap folds away. Holding a finger on its head opens its menu: connect
/// to the best of its servers, its settings, and the rest.
class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({required this.state, required this.group});

  final AppState state;
  final SubscriptionGroup group;

  Future<void> _menu(BuildContext context, Offset at) async {
    final s = S.of(context);
    final page = group.page;
    final action = await menuAt<String>(context, at, [
      PopupMenuItem(value: 'auto', child: Text(s.autoConnect)),
      PopupMenuItem(value: 'edit', child: Text(s.editSubscription)),
      PopupMenuItem(value: 'update', child: Text(s.updateNow)),
      PopupMenuItem(value: 'copy', child: Text(s.copyLink)),
      PopupMenuItem(value: 'qr', child: Text(s.showQr)),
      PopupMenuItem(value: 'delete', child: Text(s.deleteSubscription)),
    ]);
    if (action == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    switch (action) {
      case 'auto':
        try {
          final chosen = await state.autoConnect(group);
          messenger.showSnackBar(SnackBar(content: Text(chosen == null ? s.autoNoneAnswered : s.autoConnecting(chosen.shown))));
        } on ControlError catch (e) {
          messenger.showSnackBar(SnackBar(content: Text(e.code == ControlError.denied ? s.vpnDenied : e.message)));
        }
      case 'edit':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SubscriptionScreen(state: state, url: page.url)));
      case 'update':
        try {
          final changed = await state.updateSubscription(group);
          messenger.showSnackBar(SnackBar(content: Text(changed ? s.subscriptionChanged : s.subscriptionSame)));
        } on ControlError catch (e) {
          messenger.showSnackBar(SnackBar(content: Text(e.message)));
        }
      case 'copy':
        await Clipboard.setData(ClipboardData(text: page.url));
        messenger.showSnackBar(SnackBar(content: Text('${s.linkCopied}. ${s.linkIsSecret}')));
      case 'qr':
        await showPageQr(context, page);
      case 'delete':
        await askToDeleteSubscription(context, state, group);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final page = group.page;
    final open = !state.closed.contains(page.url);
    final left = page.left;
    final expires = page.expires;
    final now = DateTime.now();
    final usage = [
      if (left != null) s.accountLeft(s.amount(left), s.amount(page.total)) else if (page.used > 0) s.accountUsed(s.amount(page.used)),
      if (expires != null)
        expires.isAfter(now) ? s.accountUntil(s.date(expires.toLocal()), expires.difference(now).inDays) : s.accountEnded,
    ].join(s.listSeparator);
    // What is left of the account goes under the card, not in its head:
    // the head names the subscription and whose it is.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Group(
          children: [
            _GroupHead(
              title: page.shown,
              line: page.customer,
              open: open,
              onTap: () => state.toggleGroup(page.url),
              onLongPress: (at) => _menu(context, at),
            ),
            if (open) for (final p in group.profiles) _ProfileTile(state: state, profile: p),
          ],
        ),
        if (usage.isNotEmpty)
          Padding(
            key: ValueKey('left-${page.url}'),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(usage, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                if (left != null) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: page.total > 0 ? (page.used / page.total).clamp(0.0, 1.0) : 0,
                      minHeight: 4,
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: left == 0 ? scheme.error : scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Shows the QR code of a subscription's address.
Future<void> showPageQr(BuildContext context, Subscription page) {
  final image = qrOf(page.url);
  return showDialog<void>(
    context: context,
    builder: (context) {
      final s = S.of(context);
      return AlertDialog(
        scrollable: true,
        title: Text(page.shown),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (image != null) AspectRatio(aspectRatio: 1, child: CustomPaint(painter: QrPainter(image))) else Text(s.qrTooLong),
              const SizedBox(height: 16),
              Text(s.qrBody, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
      );
    },
  );
}

/// Asks whether to delete a subscription with its servers, and does; true
/// when it did.
Future<bool> askToDeleteSubscription(BuildContext context, AppState state, SubscriptionGroup group) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) {
      final s = S.of(context);
      return AlertDialog(
        content: Text(s.deleteSubscriptionQuestion(group.page.shown, group.profiles.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.delete)),
        ],
      );
    },
  );
  if (sure != true) return false;
  await state.deleteSubscription(group.page.url);
  return true;
}

/// The head of a group of servers: its name, a line on it, and whether
/// its servers show; a tap folds them away or opens them, and holding a
/// finger on it opens its menu where it has one.
class _GroupHead extends StatelessWidget {
  const _GroupHead({required this.title, required this.line, required this.open, required this.onTap, this.onLongPress});

  final String title;
  final String line;
  final bool open;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LongPressAt(
      onLongPress: onLongPress,
      builder: (held) => InkWell(
        onTap: onTap,
        onLongPress: held,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AnimatedRotation(
                    turns: open ? 0 : -0.25,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(Icons.expand_more, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                        if (line.isNotEmpty) Text(line, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ways to add a server: its link, its QR code by the camera or in a
/// picture, or a WARP of one's own.
Future<void> showAddSheet(BuildContext context, AppState state) => showModalBottomSheet<void>(
      context: context,
      builder: (sheet) {
        final s = S.of(sheet);
        final theme = Theme.of(sheet);
        void then(Future<void> Function() action) {
          Navigator.of(sheet).pop();
          action();
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.addServer, style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                Group(
                  children: [
                    GroupTile(
                      leading: Icon(Icons.content_paste, color: theme.colorScheme.primary),
                      title: s.pasteLink,
                      onTap: () => then(() => showImportDialog(context, state)),
                    ),
                    // A QR code is read with the camera, or in a picture:
                    // what a phone has.
                    if (!onDesktop) ...[
                      GroupTile(
                        leading: Icon(Icons.qr_code_scanner, color: theme.colorScheme.primary),
                        title: s.scanQr,
                        onTap: () => then(() => readQr(context, state, camera: true)),
                      ),
                      GroupTile(
                        leading: Icon(Icons.image_outlined, color: theme.colorScheme.primary),
                        title: s.qrFromPicture,
                        onTap: () => then(() => readQr(context, state, camera: false)),
                      ),
                    ],
                    GroupTile(
                      leading: Icon(Icons.cloud_outlined, color: theme.colorScheme.primary),
                      title: s.makeWarp,
                      onTap: () => then(() => showWarpDialog(context, state)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

/// A server: its name (in a subscription, the name the panel gives it), its
/// ways, and how long its last ping took. A tap connects with it; holding
/// a finger on it opens its menu.
class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.state, required this.profile});

  final AppState state;
  final ProfileSummary profile;

  Future<void> _menu(BuildContext context, Offset at) async {
    final s = S.of(context);
    final inUse = state.status.state.busy && state.status.profile == profile.id;
    final action = await menuAt<String>(context, at, [
      PopupMenuItem(value: 'ping', enabled: !state.pinging.contains(profile.id), child: Text(s.ping)),
      PopupMenuItem(value: 'copy', child: Text(s.copyLink)),
      PopupMenuItem(value: 'qr', child: Text(s.showQr)),
      if (AppState.hasDnsTunnel(profile)) PopupMenuItem(value: 'search', child: Text(s.findResolvers)),
      if (AppState.hasCdnWay(profile)) PopupMenuItem(value: 'clean', child: Text(s.cdnFind)),
      if (profile.chains.length > 1) PopupMenuItem(value: 'order', child: Text(s.orderOfWays)),
      PopupMenuItem(value: 'delete', enabled: !inUse, child: Text(s.delete)),
    ]);
    if (action == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    switch (action) {
      case 'ping':
        try {
          await state.ping([profile.id]);
        } on ControlError catch (e) {
          messenger.showSnackBar(SnackBar(content: Text(e.message)));
        }
      case 'copy':
        final link = await state.linkOf(profile.id);
        await Clipboard.setData(ClipboardData(text: link));
        messenger.showSnackBar(SnackBar(content: Text('${s.linkCopied}. ${s.linkIsSecret}')));
      case 'qr':
        await showQrDialog(context, state, profile);
      case 'search':
        await showSearchDialog(context, state, profile);
      case 'clean':
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CdnScreen(state: state, profile: profile.id)));
      case 'order':
        await showOrderDialog(context, state, profile);
      case 'delete':
        final sure = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(s.deleteQuestion(profile.shown)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.delete)),
            ],
          ),
        );
        if (sure == true) await state.delete(profile.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final chosen = state.chosen == profile.id;
    final inUse = state.status.state.busy && state.status.profile == profile.id;
    final ways = [
      for (var i = 0; i < profile.chains.length; i++)
        if (profile.chains[i].isNotEmpty && !profile.off.contains(i)) i,
    ].length;
    final account = inUse ? state.status.account : null;
    final left = account?.left;
    final line = [
      s.waysCount(ways),
      if (left != null) s.leftShort(s.amount(left)),
    ].join(s.listSeparator);
    return GroupTile(
      title: profile.shown,
      strong: true,
      subtitle: line,
      leading: chosen
          ? DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primary),
              child: SizedBox.square(dimension: 24, child: Icon(Icons.check, size: 16, color: scheme.onPrimary)),
            )
          : DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: scheme.outline, width: 2)),
              child: const SizedBox.square(dimension: 24),
            ),
      trailing: _Ping(state: state, id: profile.id),
      onTap: () => state.switchTo(profile.id),
      onLongPress: (at) => _menu(context, at),
    );
  }
}

/// How long the last ping of a profile took, green; or why it found no
/// answer, red; or that it is being pinged.
class _Ping extends StatelessWidget {
  const _Ping({required this.state, required this.id});

  final AppState state;
  final String id;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (state.pinging.contains(id)) {
      return const Padding(
        padding: EdgeInsetsDirectional.only(start: 8, end: 4),
        child: SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final r = state.pings[id];
    if (r == null) return const SizedBox.shrink();
    final (text, color) = pingLook(context, r.ms, r.reason, r.health);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Tooltip(
        message: r.error,
        child: Text(
          text,
          textDirection: r.answered ? TextDirection.ltr : null,
          style: theme.textTheme.labelMedium?.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }
}

/// How a ping is said: the time it took, green, or grey with a question mark
/// where it is not known whether more than the first bytes come through; or
/// why there was no answer, red, or grey where it was not to be tried.
(String, Color) pingLook(BuildContext context, int ms, String reason, String health) {
  final s = S.of(context);
  final scheme = Theme.of(context).colorScheme;
  return switch (reason) {
    _ when ms > 0 && health == 'unknown' => ('${s.milliseconds(ms)} ?', scheme.onSurfaceVariant),
    _ when ms > 0 => (s.milliseconds(ms), Signal.of(context).connectedText),
    'choked' => (s.pingChoked, scheme.error),
    'timeout' => (s.pingTimeout, scheme.error),
    'in_use' => (s.pingInUse, scheme.onSurfaceVariant),
    'no_way' => (s.pingNoWay, scheme.onSurfaceVariant),
    'same_kind' => (s.pingSameKind, scheme.onSurfaceVariant),
    _ => (s.pingFailed, scheme.error),
  };
}

/// Asks for a link and stores its profile. The clipboard's link, if it
/// holds one, is offered.
Future<void> showImportDialog(BuildContext context, AppState state, {String? link}) async {
  var initial = link ?? '';
  if (initial.isEmpty) {
    final clip = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
    if (clip.startsWith('novra://') || AppState.isPage(clip)) initial = clip;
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
        // A page that could not be fetched says why; a link, that it is
        // not one.
        _error = e.code == ControlError.invalid && !AppState.isPage(_text.text.trim()) ? s.badLink : e.message;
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

/// Reads a QR code, with the camera or in a picture, and offers to add the
/// profile of the link it holds.
Future<void> readQr(BuildContext context, AppState state, {required bool camera}) async {
  final s = S.of(context);
  final messenger = ScaffoldMessenger.of(context);
  String? text;
  try {
    text = camera ? await state.control.scanQr(s.scanPrompt) : await state.control.qrInPicture();
  } on ControlError catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text(switch (e.code) {
        ControlError.noCamera => s.noCamera,
        ControlError.noQr => s.noQrInPicture,
        ControlError.noPictures => s.noPictures,
        _ => e.message,
      }),
    ));
    return;
  }
  // Nothing was read: the user went back.
  if (text == null) return;
  text = text.trim();
  if (!text.startsWith('novra://') && !AppState.isPage(text)) {
    messenger.showSnackBar(SnackBar(content: Text(s.notANovraQr)));
    return;
  }
  if (!context.mounted) return;
  await showImportDialog(context, state, link: text);
}

/// The QR code of a profile's link, for another phone to read: or, for a
/// link too long for one, says so.
QrImage? qrOf(String link) {
  try {
    // The least redundancy holds the most: read off a screen, a code
    // needs little of it.
    return QrImage(QrCode(payload: QrPayload.fromString(link), errorCorrectLevel: QrErrorCorrectLevel.low));
  } on InputTooLongException {
    return null;
  }
}

/// Shows the QR code of a profile's link.
Future<void> showQrDialog(BuildContext context, AppState state, ProfileSummary profile) async {
  final link = await state.linkOf(profile.id);
  if (!context.mounted) return;
  final image = qrOf(link);
  await showDialog<void>(
    context: context,
    builder: (context) {
      final s = S.of(context);
      final theme = Theme.of(context);
      return AlertDialog(
        scrollable: true,
        title: Text(profile.name.isEmpty ? profile.id : profile.name),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (image != null)
                AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(key: const ValueKey('qr'), painter: QrPainter(image)),
                )
              else
                Text(s.qrTooLong, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              Text(s.qrBody, style: theme.textTheme.bodySmall),
              if (isWarp(profile)) ...[
                const SizedBox(height: 8),
                Text(s.warpQrNote, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
      );
    },
  );
}

/// Draws a QR code dark on light, with the margin of four modules around it
/// that readers look for, whatever the app's colours.
class QrPainter extends CustomPainter {
  QrPainter(this.image);

  final QrImage image;
  static const _margin = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final count = image.moduleCount + 2 * _margin;
    final module = size.shortestSide / count;
    canvas.drawRect(Offset.zero & Size.square(size.shortestSide), Paint()..color = const Color(0xFFFFFFFF));
    final dark = Path();
    for (var row = 0; row < image.moduleCount; row++) {
      for (var col = 0; col < image.moduleCount; col++) {
        if (image.isDark(row, col)) {
          dark.addRect(Rect.fromLTWH((col + _margin) * module, (row + _margin) * module, module, module));
        }
      }
    }
    canvas.drawPath(dark, Paint()..color = const Color(0xFF000000));
  }

  @override
  bool shouldRepaint(QrPainter old) => !identical(old.image, image);
}

/// Looks for resolvers that carry a profile's DNS tunnel from this network,
/// and says how it goes.
Future<void> showSearchDialog(BuildContext context, AppState state, ProfileSummary profile) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _SearchDialog(state: state, profile: profile),
    );

class _SearchDialog extends StatefulWidget {
  const _SearchDialog({required this.state, required this.profile});

  final AppState state;
  final ProfileSummary profile;

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  /// Why the search did not start, if it did not.
  String? _refused;

  /// The user's own resolver, to add and search again with.
  final _own = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Once the dialog is up: what the search says changes what is drawn.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _refused = null);
    try {
      await widget.state.findResolvers(widget.profile.id);
    } on ControlError catch (e) {
      if (!mounted) return;
      final s = S.of(context);
      setState(() => _refused = e.code == ControlError.busy ? s.searchBusy : e.message);
    }
  }

  /// Puts what was written among the user's own resolvers, which a search
  /// tries first, and searches again.
  Future<void> _addAndSearch() async {
    final have = widget.state.dnsResolvers;
    final added = <String>[];
    for (final r in _own.text.split(RegExp(r'[\s,،;]+'))) {
      final resolver = r.trim();
      if (resolver.isNotEmpty && !have.contains(resolver) && !added.contains(resolver)) added.add(resolver);
    }
    try {
      if (added.isNotEmpty) await widget.state.setDns(resolvers: [...have, ...added]);
    } on ControlError catch (e) {
      if (mounted) setState(() => _refused = e.message);
      return;
    }
    _own.clear();
    await _start();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final search = widget.state.search;
        final mine = _refused == null && search != null && search.profile == widget.profile.id ? search : null;
        final searching = mine?.searching ?? false;
        final found = mine?.found ?? const <FoundResolver>[];
        // Back while it searches stops the search, and the dialog stays
        // to say so: a search left running would refuse the next one.
        return PopScope(
          canPop: !searching,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) widget.state.stopSearch().catchError((Object _) {});
          },
          child: AlertDialog(
            scrollable: true,
            title: Text(s.findResolvers),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.findResolversBody, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Text(s.searchZoneNote, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  if (mine != null && searching) ...[
                    LinearProgressIndicator(value: mine.total > 0 ? mine.done / mine.total : null),
                    const SizedBox(height: 8),
                    Text(s.searchProgress(mine.done, mine.total, found.length), style: theme.textTheme.bodySmall),
                  ],
                  if (mine != null && mine.state == 'done') Text(s.searchFound(found.length), style: theme.textTheme.titleSmall),
                  if (mine != null && mine.state == 'failed')
                    Text(s.searchFailed, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                  if (mine != null && mine.state == 'cancelled') Text(s.searchStopped, style: theme.textTheme.bodyMedium),
                  if (_refused != null)
                    Text(_refused!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                  if (found.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    // Every one found, each with its service.
                    for (final f in found)
                      Padding(
                        key: ValueKey('found ${f.resolver}'),
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(f.resolver,
                                        textDirection: TextDirection.ltr,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall),
                                  ),
                                  if (s.serviceName(f.service) != f.service)
                                    Text(s.serviceName(f.service),
                                        style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
                                ],
                              ),
                            ),
                            if (f.rttMs > 0) Text(s.millis(f.rttMs), style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                  ],
                  if (!searching) ...[
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('own resolver'),
                      controller: _own,
                      keyboardType: TextInputType.url,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: s.searchOwn,
                        hintText: s.dnsAddHint,
                        hintMaxLines: 3,
                        border: const OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _addAndSearch(),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.tonal(onPressed: _addAndSearch, child: Text(s.searchAddAndAgain)),
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextButton.icon(
                    key: const ValueKey('to resolvers'),
                    icon: const Icon(Icons.dns_outlined),
                    label: Text(s.dnsTitle),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DnsScreen(state: widget.state))),
                  ),
                ],
              ),
            ),
            actions: [
              if (searching)
                TextButton(onPressed: () => widget.state.stopSearch().catchError((Object _) {}), child: Text(s.stop))
              else
                TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close)),
            ],
          ),
        );
      },
    );
  }
}

/// Whether a profile is WARP's: one device, whatever its ways.
bool isWarp(ProfileSummary profile) => profile.chains.any((chain) => chain.any((stage) => stage.startsWith('warp-')));

/// Puts a profile's ways in another order.
Future<void> showOrderDialog(BuildContext context, AppState state, ProfileSummary profile) => showDialog<void>(
      context: context,
      builder: (context) => _OrderDialog(state: state, profile: profile),
    );

class _OrderDialog extends StatefulWidget {
  const _OrderDialog({required this.state, required this.profile});

  final AppState state;
  final ProfileSummary profile;

  @override
  State<_OrderDialog> createState() => _OrderDialogState();
}

class _OrderDialogState extends State<_OrderDialog> {
  late final List<int> _order = [for (var i = 0; i < widget.profile.chains.length; i++) i];
  late final Set<int> _off = {...widget.profile.off};
  bool _saving = false;
  String? _error;

  // The ways being pinged, and what the last ping found of each.
  Set<int> _pinging = {};
  Map<int, WayPing> _pings = {};

  // Pings every way that is on, as the screen has them, each on its own.
  Future<void> _ping() async {
    final ways = [for (final c in _order) if (!_off.contains(c)) c];
    setState(() {
      _pinging = ways.toSet();
      _error = null;
    });
    try {
      final found = await widget.state.pingWays(widget.profile.id, ways);
      if (mounted) setState(() => _pings = {..._pings, ...found});
    } on ControlError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _pinging = {});
    }
  }

  // A way dragged from one place to another.
  void _move(int from, int to) => setState(() => _order.insert(to, _order.removeAt(from)));

  // A tap on a way turns it on or off.
  void _toggle(int chain) => setState(() => _off.contains(chain) ? _off.remove(chain) : _off.add(chain));

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.state.reorder(widget.profile.id, _order, off: _off, was: widget.profile);
      if (mounted) Navigator.pop(context);
    } on ControlError catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final chains = widget.profile.chains;
    final changed = [for (var i = 0; i < _order.length; i++) _order[i] != i].contains(true) ||
        _off.length != widget.profile.off.length ||
        !_off.containsAll(widget.profile.off);
    final allOff = _off.length == chains.length;
    // A Dialog of its own: AlertDialog measures its content's width, which a
    // list that can be reordered cannot be asked.
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 20, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.orderOfWays, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.orderBody, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 8),
                      ReorderableListView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        onReorderItem: _saving ? (_, _) {} : _move,
                        children: [
                          for (var k = 0; k < _order.length; k++)
                            _WayRow(
                              key: ValueKey('way-${_order[k]}'),
                              chain: _order[k],
                              index: k,
                              name: '${s.number('${k + 1}')}. ${s.stage(wayOf(chains[_order[k]]))}',
                              on: !_off.contains(_order[k]),
                              enabled: !_saving,
                              onTap: () => _toggle(_order[k]),
                              pinging: _pinging.contains(_order[k]),
                              ping: _pings[_order[k]],
                            ),
                        ],
                      ),
                      if (allOff) Text(s.oneWayOn, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                      if (_error != null) Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // Every way that is on, tried on its own.
                  TextButton.icon(
                    key: const ValueKey('ping-ways'),
                    onPressed: allOff || _saving || _pinging.isNotEmpty ? null : _ping,
                    icon: const Icon(Icons.speed, size: 20),
                    label: Text(s.ping),
                  ),
                  const Spacer(),
                  TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: Text(s.cancel)),
                  TextButton(onPressed: !changed || allOff || _saving ? null : _save, child: Text(s.save)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One way in the order dialog: a tap turns it on or off; dragged by its
/// handle, it goes elsewhere in the order.
class _WayRow extends StatelessWidget {
  const _WayRow({
    super.key,
    required this.chain,
    required this.index,
    required this.name,
    required this.on,
    required this.enabled,
    required this.onTap,
    this.pinging = false,
    this.ping,
  });

  final int chain;
  final int index;
  final String name;
  final bool on;
  final bool enabled;
  final VoidCallback onTap;

  /// Whether the way is being pinged, and what its last ping found.
  final bool pinging;
  final WayPing? ping;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: Row(
        children: [
          ReorderableDragStartListener(
            key: ValueKey('drag-$chain'),
            index: index,
            enabled: enabled,
            child: Tooltip(
              message: s.dragToOrder,
              child: SizedBox(
                width: 44,
                height: 52,
                child: Icon(Icons.drag_indicator, color: scheme.outline, semanticLabel: s.dragToOrder),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              toggled: on,
              button: true,
              child: InkWell(
                key: ValueKey('on-$chain'),
                borderRadius: BorderRadius.circular(12),
                onTap: enabled ? onTap : null,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(4, 14, 8, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: on ? null : theme.disabledColor,
                            decoration: on ? null : TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                      if (on && pinging)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(start: 8),
                          child: SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      else if (on && ping != null)
                        Builder(builder: (context) {
                          final (text, color) = pingLook(context, ping!.ms, ping!.reason, ping!.health);
                          return Padding(
                            key: ValueKey('ping-$chain'),
                            padding: const EdgeInsetsDirectional.only(start: 8),
                            child: Text(
                              text,
                              textDirection: ping!.answered ? TextDirection.ltr : null,
                              style: theme.textTheme.labelMedium?.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
                            ),
                          );
                        }),
                      const SizedBox(width: 8),
                      if (on)
                        Icon(Icons.check_circle, color: scheme.primary, size: 22)
                      else
                        Text(s.off, style: theme.textTheme.labelMedium?.copyWith(color: theme.disabledColor)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
