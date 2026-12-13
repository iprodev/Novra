// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'profiles.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// A subscription's settings: its name, its address, how often it is
/// fetched again; its address to copy or show as a QR code; fetching it
/// now, and deleting it with its servers.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, required this.state, required this.url});

  final AppState state;

  /// The page, as it was when the screen opened.
  final String url;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  /// How often a page can be asked to be fetched again: -1 never, 0 as
  /// the page says, else every so many hours.
  static const choices = [-1, 0, 1, 2, 5, 6, 12, 24, 48];

  late final Subscription? _page = _find();
  late final _name = TextEditingController(text: _page?.name ?? '');
  late final _url = TextEditingController(text: _page?.url ?? widget.url);
  late int _hours = _page?.hours ?? 0;
  bool _busy = false;
  String? _error;

  Subscription? _find() {
    for (final group in widget.state.subscriptionGroups) {
      if (group.page.url == widget.url) return group.page;
    }
    return null;
  }

  SubscriptionGroup? get _group {
    for (final group in widget.state.subscriptionGroups) {
      if (group.page.url == widget.url) return group;
    }
    return null;
  }

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } on ControlError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _run(() async {
        final page = _page;
        final url = _url.text.trim();
        if (page == null) return;
        if (!AppState.isPage(url)) {
          setState(() => _error = S.of(context).badPage);
          return;
        }
        await widget.state.setSubscription(
          page.url,
          name: _name.text.trim() == page.name ? null : _name.text.trim(),
          hours: _hours == page.hours ? null : _hours,
          newUrl: url == page.url ? null : url,
        );
        if (mounted) Navigator.of(context).pop();
      });

  Future<void> _update() => _run(() async {
        final group = _group;
        if (group == null) return;
        final s = S.of(context);
        final messenger = ScaffoldMessenger.of(context);
        final changed = await widget.state.updateSubscription(group);
        messenger.showSnackBar(SnackBar(content: Text(changed ? s.subscriptionChanged : s.subscriptionSame)));
      });

  Future<void> _delete() async {
    final page = _page;
    final group = _group;
    if (page == null || group == null) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) {
        final s = S.of(context);
        return AlertDialog(
          content: Text(s.deleteSubscriptionQuestion(page.shown, group.profiles.length)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.delete)),
          ],
        );
      },
    );
    if (sure != true) return;
    await _run(() async {
      await widget.state.deleteSubscription(page.url);
      if (mounted) Navigator.of(context).pop();
    });
  }

  String _hoursLabel(S s, int h, Subscription page) => switch (h) {
        -1 => s.autoUpdateOff,
        0 => page.everyHours > 0 ? s.autoUpdateFromPanelEvery(s.everyHours(page.everyHours.round())) : s.autoUpdateFromPanel,
        _ => s.everyHours(h),
      };

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final page = _page;
    if (page == null) return SubScreen(title: s.editSubscription, children: [Text(s.subscriptionGone)]);
    final image = qrOf(page.url);
    return SubScreen(
      title: page.shown,
      children: [
        TextField(
          controller: _name,
          maxLength: 64,
          decoration: InputDecoration(
            labelText: s.subscriptionName,
            hintText: page.title.isNotEmpty ? page.title : Uri.tryParse(page.url)?.host,
            helperText: s.subscriptionNameHelp,
            helperMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _url,
          textDirection: TextDirection.ltr,
          keyboardType: TextInputType.url,
          minLines: 1,
          maxLines: 3,
          style: theme.textTheme.bodySmall,
          decoration: InputDecoration(labelText: s.subscriptionAddress, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 20),
        Group(
          heading: s.autoUpdate,
          children: [
            RadioGroup<int>(
              groupValue: _hours,
              onChanged: (h) => setState(() => _hours = h ?? 0),
              child: Column(
                children: [
                  for (final h in choices)
                    RadioListTile<int>(value: h, dense: true, title: Text(_hoursLabel(s, h, page))),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Group(
          children: [
            GroupTile(
              leading: Icon(Icons.refresh, color: scheme.primary),
              title: s.updateNow,
              chevron: false,
              onTap: _busy ? null : _update,
            ),
            GroupTile(
              leading: Icon(Icons.copy, color: scheme.primary),
              title: s.copyLink,
              chevron: false,
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: page.url));
                messenger.showSnackBar(SnackBar(content: Text('${s.linkCopied}. ${s.linkIsSecret}')));
              },
            ),
            GroupTile(
              leading: Icon(Icons.qr_code, color: scheme.primary),
              title: s.showQr,
              chevron: false,
              onTap: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  scrollable: true,
                  title: Text(page.shown),
                  content: SizedBox(
                    width: 360,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (image != null)
                          AspectRatio(aspectRatio: 1, child: CustomPaint(painter: QrPainter(image)))
                        else
                          Text(s.qrTooLong),
                        const SizedBox(height: 16),
                        Text(s.qrBody, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
                ),
              ),
            ),
            GroupTile(
              leading: Icon(Icons.delete_outline, color: scheme.error),
              title: s.deleteSubscription,
              chevron: false,
              onTap: _busy ? null : _delete,
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(s.save),
        ),
      ],
    );
  }
}
