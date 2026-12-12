// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import 'control.dart';
import 'models.dart';
import 'platform.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// The servers: which one the ring connects with, and how to add one.
class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final empty = state.profiles.isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(s.servers)),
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
                        Group(children: [for (final p in state.profiles) _ProfileTile(state: state, profile: p)]),
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 8, 0),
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

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.state, required this.profile});

  final AppState state;
  final ProfileSummary profile;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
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
    final menu = PopupMenuButton<String>(
        onSelected: (action) async {
          final messenger = ScaffoldMessenger.of(context);
          if (action == 'copy') {
            final link = await state.linkOf(profile.id);
            await Clipboard.setData(ClipboardData(text: link));
            messenger.showSnackBar(SnackBar(content: Text('${s.linkCopied}. ${s.linkIsSecret}')));
          } else if (action == 'qr' && context.mounted) {
            await showQrDialog(context, state, profile);
          } else if (action == 'search' && context.mounted) {
            await showSearchDialog(context, state, profile);
          } else if (action == 'order' && context.mounted) {
            await showOrderDialog(context, state, profile);
          } else if (action == 'refresh') {
            try {
              final changed = await state.refreshSubscription(profile.id);
              messenger.showSnackBar(SnackBar(content: Text(changed ? s.subscriptionChanged : s.subscriptionSame)));
            } on ControlError catch (e) {
              messenger.showSnackBar(SnackBar(content: Text(e.message)));
            }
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
          PopupMenuItem(value: 'qr', child: Text(s.showQr)),
          if (AppState.hasDnsTunnel(profile)) PopupMenuItem(value: 'search', child: Text(s.findResolvers)),
          if (profile.subscription.isNotEmpty) PopupMenuItem(value: 'refresh', child: Text(s.updateFromSubscription)),
          if (profile.chains.length > 1) PopupMenuItem(value: 'order', child: Text(s.orderOfWays)),
          PopupMenuItem(value: 'delete', enabled: !inUse, child: Text(s.delete)),
        ],
    );
    return GroupTile(
      title: profile.name.isEmpty ? profile.id : profile.name,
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
      trailing: menu,
      onTap: () => state.switchTo(profile.id),
    );
  }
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

  @override
  void initState() {
    super.initState();
    // Once the dialog is up: what the search says changes what is drawn.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    try {
      await widget.state.findResolvers(widget.profile.id);
    } on ControlError catch (e) {
      if (!mounted) return;
      final s = S.of(context);
      setState(() => _refused = e.code == ControlError.busy ? s.searchBusy : e.message);
    }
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
                    for (final f in found.take(5))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(f.resolver,
                                  textDirection: TextDirection.ltr,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall),
                            ),
                            if (f.rttMs > 0) Text(s.millis(f.rttMs), style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                  ],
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
      await widget.state.reorder(widget.profile.id, _order, off: _off);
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
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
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
  });

  final int chain;
  final int index;
  final String name;
  final bool on;
  final bool enabled;
  final VoidCallback onTap;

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
