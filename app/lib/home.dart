// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'route_view.dart';
import 'state.dart';
import 'strings.dart';
import 'theme.dart';

/// Whether the device is connected, the way it takes, and the one button.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state, required this.onProfiles, required this.onLog});

  final AppState state;
  final VoidCallback onProfiles;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final signal = Signal.of(context);
    final status = state.status;
    final profile = state.chosenProfile;
    final connecting = status.state == EngineState.connecting || status.state == EngineState.reconnecting;

    final headline = switch (status.state) {
      EngineState.connected => signal.connected,
      EngineState.failed => signal.failure,
      _ => theme.colorScheme.onSurface,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Novra'),
        actions: [
          IconButton(onPressed: onLog, tooltip: s.log, icon: const Icon(Icons.receipt_long_outlined)),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.state(status.state), style: theme.textTheme.displaySmall?.copyWith(color: headline)),
              if (status.state == EngineState.failed && status.refusal.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(s.refusal(status.refusal), style: theme.textTheme.bodyLarge?.copyWith(color: signal.failure)),
                )
              else if (status.state == EngineState.failed || status.state == EngineState.reconnecting)
                if (status.error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      status.error,
                      textDirection: TextDirection.ltr,
                      textAlign: Directionality.of(context) == TextDirection.rtl ? TextAlign.right : TextAlign.left,
                      style: theme.textTheme.bodySmall,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              if (state.unreachable != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(s.engineGone, style: theme.textTheme.bodyMedium?.copyWith(color: signal.failure)),
                ),
              if (status.state == EngineState.connected) ...[
                if (status.account != null) _AccountView(account: status.account!),
                _Measure(state: state),
              ],
              // Whether it is connected is all the screen says of the
              // connection: how, and what it carried, are in its details.
              Expanded(
                child: Center(
                  child: connecting
                      ? const SizedBox.square(dimension: 96, child: CircularProgressIndicator(strokeWidth: 6))
                      : Icon(
                          switch (status.state) {
                            EngineState.connected => Icons.verified_user,
                            EngineState.failed => Icons.gpp_bad_outlined,
                            _ => Icons.shield_outlined,
                          },
                          size: 128,
                          color: switch (status.state) {
                            EngineState.connected => signal.connected,
                            EngineState.failed => signal.failure,
                            _ => theme.colorScheme.outlineVariant,
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),
              _ProfileRow(name: profile?.name, onTap: onProfiles),
              const SizedBox(height: 12),
              _Action(state: state),
            ],
          ),
        ),
      ),
    );
  }
}

/// How the connection goes: the way in use, from the internet to this
/// device, the ways beside it, and what it carried. Asked for, not shown.
class DetailsSheet extends StatelessWidget {
  const DetailsSheet({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final status = state.status;
        final stages = stagesOf(status.chain);
        final parts = [
          '${s.sent} ${s.bytes(status.sent)}',
          '${s.received} ${s.bytes(status.received)}',
          if (status.direct > 0) s.direct(s.number('${status.direct}')),
          if (status.blocked > 0) s.blocked(s.number('${status.blocked}')),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.details, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Wrap(spacing: 16, runSpacing: 2, children: [for (final part in parts) Text(part, style: theme.textTheme.bodyMedium)]),
                if (status.extra.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(s.extraWays(status.extra.length, split: state.waysMode == 'split'), style: theme.textTheme.bodyMedium),
                  ),
                if (stages.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: RouteView(
                        stops: [s.internet, for (final stage in stages) s.stage(stage), s.thisPhone],
                        mode: status.state == EngineState.connected ? RouteMode.open : RouteMode.progress,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.close)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What the server says of the user's account: what is left, and until
/// when.
class _AccountView extends StatelessWidget {
  const _AccountView({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final signal = Signal.of(context);
    final left = account.left;
    final expires = account.expires;
    String? until;
    if (expires != null) {
      final remaining = expires.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        until = s.accountEnded;
      } else {
        // The last day the access covers, as the server's operator gave
        // it: a date means to the end of that day, in UTC.
        final last = expires.toUtc().subtract(const Duration(seconds: 1));
        final days = (remaining.inSeconds / Duration.secondsPerDay).ceil();
        until = s.accountUntil(s.date(DateTime.utc(last.year, last.month, last.day)), days);
      }
    }
    final low = left != null && left < account.quota ~/ 10;
    return Padding(
      key: const ValueKey('account'),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            left != null ? s.accountLeft(s.amount(left), s.amount(account.quota)) : s.accountUsed(s.amount(account.used)),
            style: theme.textTheme.bodyMedium?.copyWith(color: low ? signal.failure : null),
          ),
          if (left != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: LinearProgressIndicator(
                value: account.quota == 0 ? 0 : (left / account.quota).clamp(0.0, 1.0),
                color: low ? signal.failure : signal.connected,
              ),
            ),
          if (until != null) Text(until, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// What can be asked of a connection: how fast it is, and, for WARP over
/// MASQUE, a faster way.
class _Measure extends StatelessWidget {
  const _Measure({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    void open(Widget sheet) => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => sheet,
        );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 8,
        children: [
          TextButton.icon(
            onPressed: () => open(SpeedSheet(state: state)),
            icon: const Icon(Icons.speed),
            label: Text(s.speedTest),
          ),
          if (fasterWayFor(state.status.chain))
            TextButton.icon(
              onPressed: () => open(FasterSheet(state: state)),
              icon: const Icon(Icons.alt_route),
              label: Text(s.fasterWay),
            ),
          TextButton.icon(
            onPressed: () => open(DetailsSheet(state: state)),
            icon: const Icon(Icons.info_outline),
            label: Text(s.details),
          ),
        ],
      ),
    );
  }
}

/// A sheet that does one thing when asked, says that it is at it, and then
/// what came of it.
abstract class _AskSheet<T> extends StatefulWidget {
  const _AskSheet({super.key, required this.state});

  final AppState state;
}

abstract class _AskSheetState<T, W extends _AskSheet<T>> extends State<W> {
  bool _running = false;
  T? _result;
  String? _error;

  Future<T> ask();

  Future<void> _start() async {
    setState(() {
      _running = true;
      _result = null;
      _error = null;
    });
    try {
      final result = await ask();
      if (mounted) setState(() => _result = result);
    } on ControlError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  String title(S s);
  String body(S s);
  String working(S s);
  List<Widget> resultOf(BuildContext context, T result);

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final result = _result;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title(s), style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            if (_running) ...[
              Text(working(s), style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ] else if (_error != null)
              Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: Signal.of(context).failure))
            else if (result != null)
              ...resultOf(context, result)
            else
              Text(body(s), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.close)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _running ? null : _start,
                    child: Text(result == null && _error == null ? s.start : s.again),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The speed of the connection, through the tunnel.
class SpeedSheet extends _AskSheet<SpeedResult> {
  const SpeedSheet({super.key, required super.state});

  @override
  State<SpeedSheet> createState() => _SpeedSheetState();
}

class _SpeedSheetState extends _AskSheetState<SpeedResult, SpeedSheet> {
  @override
  Future<SpeedResult> ask() => widget.state.speed();

  @override
  String title(S s) => s.speedTitle;
  @override
  String body(S s) => s.speedBody;
  @override
  String working(S s) => s.speedWorking;

  @override
  List<Widget> resultOf(BuildContext context, SpeedResult r) {
    final s = S.of(context);
    final theme = Theme.of(context);
    Widget row(String name, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(name, style: theme.textTheme.bodyLarge)),
              Text(value, style: theme.textTheme.titleMedium),
            ],
          ),
        );
    return [
      row(s.download, r.downError.isEmpty ? s.mbit(r.downBps) : s.failed),
      row(s.upload, r.upError.isEmpty ? s.mbit(r.upBps) : s.failed),
      row(s.latency, '${s.millis(r.latencyMs)} (±${s.number('${r.jitterMs}')})'),
      const SizedBox(height: 8),
      Text(s.speedMoved(s.bytes(r.downBytes + r.upBytes), r.colo), style: theme.textTheme.bodySmall),
    ];
  }
}

/// A faster way to WARP's endpoint, for WARP over MASQUE.
class FasterSheet extends _AskSheet<FasterResult> {
  const FasterSheet({super.key, required super.state});

  @override
  State<FasterSheet> createState() => _FasterSheetState();
}

class _FasterSheetState extends _AskSheetState<FasterResult, FasterSheet> {
  @override
  Future<FasterResult> ask() => widget.state.faster();

  @override
  String title(S s) => s.fasterTitle;
  @override
  String body(S s) => s.fasterBody;
  @override
  String working(S s) => s.fasterWorking;

  @override
  List<Widget> resultOf(BuildContext context, FasterResult r) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final text = r.moved
        ? s.fasterMoved(r.wayMs, r.fastestMs)
        : r.error.isNotEmpty
            ? s.fasterNotUsed(r.fastestMs)
            : r.fastest.isEmpty
                ? s.fasterNone(r.tried)
                : s.fasterStayed(r.wayMs, r.tried, r.answered);
    return [
      Text(text, style: theme.textTheme.bodyLarge),
      if (r.error.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(r.error, textDirection: TextDirection.ltr, style: theme.textTheme.bodySmall, maxLines: 4, overflow: TextOverflow.ellipsis),
      ],
      if (r.moved) ...[
        const SizedBox(height: 6),
        Text(s.compareAgain, style: theme.textTheme.bodySmall),
      ],
    ];
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.name, required this.onTap});

  final String? name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name ?? s.noProfile,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.unfold_more, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// The one button: what it says is what it does.
class _Action extends StatefulWidget {
  const _Action({required this.state});

  final AppState state;

  @override
  State<_Action> createState() => _ActionState();
}

class _ActionState extends State<_Action> {
  bool _asking = false;

  Future<void> _run(Future<void> Function() action) async {
    final s = S.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _asking = true);
    try {
      await action();
    } on ControlError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.code == ControlError.denied ? s.vpnDenied : e.message)));
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = widget.state;
    final big = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 17, fontWeight: FontWeight.w700),
    );
    if (state.profiles.isEmpty) {
      return FilledButton(onPressed: null, child: Text(s.connect));
    }
    return switch (state.status.state) {
      EngineState.idle || EngineState.failed => FilledButton(
          onPressed: _asking ? null : () => _run(state.connect),
          child: Text(s.connect),
        ),
      // Connected is the state to stay in: the way out of it is there,
      // and quiet.
      EngineState.connected => OutlinedButton(
          style: big,
          onPressed: _asking ? null : () => _run(state.disconnect),
          child: Text(s.disconnect),
        ),
      EngineState.connecting || EngineState.reconnecting => OutlinedButton(
          style: big,
          onPressed: _asking ? null : () => _run(state.disconnect),
          child: Text(s.cancel),
        ),
      EngineState.disconnecting => OutlinedButton(style: big, onPressed: null, child: Text(s.disconnect)),
    };
  }
}
