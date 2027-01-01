// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'log.dart';
import 'models.dart';
import 'state.dart';
import 'strings.dart';
import 'theme.dart';
import 'ui.dart';

/// Whether the device is connected, and the one button that changes it:
/// the ring. Under it the server, and what is left of its account; the
/// rest is in the details.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state, required this.onServers});

  final AppState state;
  final VoidCallback onServers;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final signal = Signal.of(context);
    final status = state.status;
    final connected = status.state == EngineState.connected;
    // Why it did not connect, in a sentence; what the engine said is in
    // the log.
    final why = state.unreachable != null
        ? s.engineGone
        : status.state == EngineState.failed
            ? (status.refusal.isNotEmpty ? s.refusal(status.refusal) : s.failedHere)
            : null;
    return Scaffold(
      appBar: AppBar(title: Text('Novra', style: TextStyle(color: theme.colorScheme.primary, fontSize: 20))),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, room) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: room.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Ring(state: state),
                        const SizedBox(height: 28),
                        _ServerChip(state: state, onServers: onServers),
                        if (connected && status.steadiness.isNotEmpty)
                          Padding(
                            key: const ValueKey('steadiness'),
                            padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                            child: Column(
                              children: [
                                Text(
                                  status.steadiness == 'unsteady' ? s.steadyNot : s.steadyMoved,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: status.steadiness == 'unsteady' ? signal.failure : signal.progress,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LogScreen(state: state))),
                                  child: Text(s.log),
                                ),
                              ],
                            ),
                          ),
                        if (status.silent.isNotEmpty && (status.state == EngineState.connecting || status.state == EngineState.reconnecting))
                          Padding(
                            key: const ValueKey('silent'),
                            padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                            child: Text(
                              status.silent == 'outside' ? s.silentOutside : s.silentAll,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(color: signal.progress),
                            ),
                          ),
                        if (state.vpnTaken.isNotEmpty && status.state == EngineState.idle)
                          Padding(
                            key: const ValueKey('taken'),
                            padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                            child: Column(
                              children: [
                                Text(
                                  state.vpnTaken == 'other' ? s.vpnTakenOther : s.vpnTakenOff,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: state.vpnTaken == 'other' ? signal.failure : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                TextButton(
                                  onPressed: state.control.openVpnSettings,
                                  child: Text(s.phoneVpnSettings),
                                ),
                              ],
                            ),
                          ),
                        if (why != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                            child: Column(
                              children: [
                                Text(
                                  why,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(color: signal.failure),
                                ),
                                if (state.unreachable == null)
                                  TextButton(
                                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LogScreen(state: state))),
                                    child: Text(s.log),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (state.engineBehind) _EngineBehind(state: state),
            if (state.news case final news?) _News(state: state, news: news),
            if (state.chosenProfile?.page case final page? when page.announce.isNotEmpty || page.support.isNotEmpty) _Notice(page: page, state: state),
            if (connected)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (status.account?.shown ?? false) _Usage(account: status.account!),
                    Center(
                      child: TextButton(
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => DetailsSheet(state: state),
                        ),
                        child: Text(s.detailsAndSpeed),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The one button. Its ring says the state, its face what a tap does.
class _Ring extends StatefulWidget {
  const _Ring({required this.state});

  final AppState state;

  @override
  State<_Ring> createState() => _RingState();
}

class _RingState extends State<_Ring> {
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
    final theme = Theme.of(context);
    final signal = Signal.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;
    final status = state.status;
    final none = state.profiles.isEmpty;
    // Nothing comes through: it is not said to be connected, and the ring
    // goes round as while connecting.
    final stalled = status.state == EngineState.connected && status.stalled;
    final working = switch (status.state) {
      EngineState.connecting || EngineState.reconnecting || EngineState.disconnecting => true,
      _ => stalled,
    };
    final (ring, ink) = switch (status.state) {
      EngineState.connected when stalled => (signal.quiet, scheme.onSurface),
      EngineState.connected => (signal.connected, signal.connectedText),
      EngineState.failed => (signal.failure, signal.failure),
      EngineState.connecting || EngineState.reconnecting || EngineState.disconnecting => (signal.quiet, scheme.onSurface),
      EngineState.idle => (scheme.outlineVariant, scheme.primary),
    };
    // What the ring says in large letters, and under it in small ones.
    final (big, small) = switch (status.state) {
      EngineState.idle => (s.connect, s.state(EngineState.idle)),
      EngineState.failed => (s.state(EngineState.failed), s.tryAgain),
      EngineState.connected when stalled => (s.stalled, s.stalledHint),
      EngineState.connected => (s.state(EngineState.connected), null),
      EngineState.connecting || EngineState.reconnecting => (s.state(status.state), s.cancel),
      EngineState.disconnecting => (s.state(EngineState.disconnecting), null),
    };
    final VoidCallback? tap = none || _asking || status.state == EngineState.disconnecting
        ? null
        : switch (status.state) {
            EngineState.idle || EngineState.failed => () => _run(state.connect),
            _ => () => _run(state.disconnect),
          };
    final label = switch (status.state) {
      EngineState.idle || EngineState.failed => s.connect,
      EngineState.connected => s.disconnect,
      _ => s.cancel,
    };
    return SizedBox.square(
      dimension: 264,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: status.carries ? signal.halo : Colors.transparent,
        ),
        child: Center(
          child: SizedBox.square(
            dimension: 220,
            child: Semantics(
              button: true,
              label: label,
              excludeSemantics: false,
              child: Material(
                color: signal.face,
                shape: CircleBorder(side: BorderSide(color: ring, width: 6)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('ring'),
                  onTap: tap,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (working)
                        Padding(
                          padding: const EdgeInsets.all(1),
                          child: CircularProgressIndicator(strokeWidth: 6, color: signal.progress),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.power_settings_new, size: 40, color: none ? scheme.outline : ink),
                            const SizedBox(height: 6),
                            Text(
                              big,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: theme.textTheme.headlineSmall?.copyWith(color: none ? scheme.outline : ink, fontSize: big.length > 10 ? 21 : 26),
                            ),
                            if (status.carries && status.since != null)
                              _Clock(since: status.since!)
                            else if (small != null)
                              Text(small, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How long the connection has been up, to the second.
class _Clock extends StatefulWidget {
  const _Clock({required this.since});

  final DateTime since;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  Timer? _ticking;

  @override
  void initState() {
    super.initState();
    _ticking = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticking?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    var up = DateTime.now().difference(widget.since);
    if (up.isNegative) up = Duration.zero;
    String two(int n) => n.toString().padLeft(2, '0');
    final text = '${two(up.inHours)}:${two(up.inMinutes % 60)}:${two(up.inSeconds % 60)}';
    return Text(
      s.number(text),
      textDirection: TextDirection.ltr,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
    );
  }
}

/// The server the ring connects with, and the way it is connected by; a
/// tap chooses another.
class _ServerChip extends StatelessWidget {
  const _ServerChip({required this.state, required this.onServers});

  final AppState state;
  final VoidCallback onServers;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final signal = Signal.of(context);
    final profile = state.chosenProfile;
    final status = state.status;
    final connected = status.state == EngineState.connected;
    final stages = stagesOf(status.chain);
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: profile == null ? onServers : () => chooseServer(context, state, onServers),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, maxWidth: 320),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 6, 12, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (profile != null) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: status.carries ? signal.connected : scheme.outline),
                    child: const SizedBox.square(dimension: 8),
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    profile == null ? s.noProfile : (profile.name.isEmpty ? profile.id : profile.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (connected && stages.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      // The way's name alone: what it is like is in the
                      // details.
                      s.viaWay(s.stage(wayOf(stages)).split(RegExp(r'[،,，]\s')).first),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Icon(profile == null ? Icons.add : Icons.expand_more, size: 20, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The servers, to choose the one the ring connects with: if one is
/// connected, the chosen one is connected in its place.
Future<void> chooseServer(BuildContext context, AppState state, VoidCallback onServers) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final s = S.of(context);
        final theme = Theme.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.chooseServer, style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Group(
                      children: [
                        for (final p in state.profiles)
                          GroupTile(
                            title: p.shown,
                            subtitle: p.page?.shown,
                            leading: Icon(
                              p.id == state.chosen ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                              color: p.id == state.chosen ? theme.colorScheme.primary : theme.colorScheme.outline,
                            ),
                            chevron: false,
                            onTap: () {
                              Navigator.of(context).pop();
                              state.switchTo(p.id);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onServers();
                  },
                  child: Text(s.manageServers),
                ),
              ],
            ),
          ),
        );
      },
    );

/// What whoever gave the subscription tells its users, and where they are
/// helped.
/// The engine that came with the app is newer than the computer's: a
/// button puts it in place, asking for the computer's password.
class _EngineBehind extends StatefulWidget {
  const _EngineBehind({required this.state});

  final AppState state;

  @override
  State<_EngineBehind> createState() => _EngineBehindState();
}

class _EngineBehindState extends State<_EngineBehind> {
  bool _busy = false;

  Future<void> _update() async {
    setState(() => _busy = true);
    try {
      await widget.state.updateEngine();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('engine-behind'),
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.system_update_alt, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s.engineBehind, style: theme.textTheme.bodyMedium)),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(onPressed: _busy ? null : _update, child: Text(s.updateEngine)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// That a newer version of the app is out: a word, where to get it, and a way to
/// have it told of no more.
class _News extends StatelessWidget {
  const _News({required this.state, required this.news});

  final AppState state;
  final ({String version, String url}) news;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('news'),
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
          child: Row(
            children: [
              Icon(Icons.system_update_alt, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(s.newVersion(news.version), style: theme.textTheme.bodyMedium)),
              TextButton(onPressed: () => state.control.openUrl(news.url), child: Text(s.getUpdate)),
              IconButton(onPressed: state.closeNews, icon: const Icon(Icons.close, size: 20), tooltip: s.close),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.page, required this.state});

  final Subscription page;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('notice'),
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (page.announce.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.campaign_outlined, size: 20, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(page.announce, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ),
              if (page.support.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () => state.control.openUrl(page.support),
                    icon: const Icon(Icons.support_agent, size: 20),
                    label: Text(s.support),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the server says of the user's account: what is left, and until
/// when.
class _Usage extends StatelessWidget {
  const _Usage({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final signal = Signal.of(context);
    final left = account.left;
    final expires = account.showsDays ? account.expires : null;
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
    return Column(
      key: const ValueKey('account'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (account.showsVolume)
          Text(
            left != null ? s.accountLeft(s.amount(left), s.amount(account.quota)) : s.accountUsed(s.amount(account.used)),
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: low ? signal.failure : null),
          ),
        if (left != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: account.quota == 0 ? 0 : (left / account.quota).clamp(0.0, 1.0),
                color: low ? signal.failure : theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          ),
        if (until != null) Text(until, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// How the connection goes: the way in use, from the internet to this
/// device, the ways beside it, and what it carried; and what can be asked
/// of it: how fast it is, and, for WARP over MASQUE, a faster way.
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
        void open(Widget sheet) {
          Navigator.of(context).pop();
          showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => sheet);
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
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
                  Text(s.connectedOver(s.stage(wayOf(stages))), style: theme.textTheme.bodyMedium),
                ],
                if (status.state == EngineState.connected) ...[
                  const SizedBox(height: 16),
                  Flexible(child: SingleChildScrollView(child: _ExitAddress(state: state, chain: status.chain))),
                ],
                const SizedBox(height: 12),
                if (status.state == EngineState.connected)
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        onPressed: () => open(SpeedSheet(state: state)),
                        icon: const Icon(Icons.speed),
                        label: Text(s.speedTest),
                      ),
                      if (fasterWayFor(status.chain))
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                          onPressed: () => open(FasterSheet(state: state)),
                          icon: const Icon(Icons.alt_route),
                          label: Text(s.fasterWay),
                        ),
                    ],
                  ),
                const SizedBox(height: 4),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.close)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Where the tunnel comes out, as public pages see it: its addresses, its
/// network, and its place. Asked once the sheet shows, and again when the
/// way in use changes.
class _ExitAddress extends StatefulWidget {
  const _ExitAddress({required this.state, required this.chain});

  final AppState state;
  final String chain;

  @override
  State<_ExitAddress> createState() => _ExitAddressState();
}

class _ExitAddressState extends State<_ExitAddress> {
  late Future<ExitAddress> _asked = widget.state.address();

  @override
  void didUpdateWidget(_ExitAddress old) {
    super.didUpdateWidget(old);
    if (old.chain != widget.chain) _asked = widget.state.address();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<ExitAddress>(
      future: _asked,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Row(
            children: [
              const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 12),
              Text(s.askingAddress, style: theme.textTheme.bodySmall),
            ],
          );
        }
        final a = snapshot.data;
        if (a == null) {
          return Row(
            children: [
              Expanded(child: Text(s.addressUnknown, style: theme.textTheme.bodySmall)),
              TextButton(onPressed: () => setState(() => _asked = widget.state.address()), child: Text(s.tryAgain)),
            ],
          );
        }
        final place = [a.city, a.region].where((p) => p.isNotEmpty).join(s.listSeparator);
        final lat = a.lat, lon = a.lon;
        // What the pages say is written left to right unless it is in
        // a script written right to left.
        bool latin(String v) => !RegExp(r'[\u0590-\u08FF]').hasMatch(v);
        final rows = <(String, String, bool)>[
          if (a.ipv4.isNotEmpty) ('IPv4', a.ipv4, true),
          if (a.ipv6.isNotEmpty) ('IPv6', a.ipv6, true),
          if (a.asn.isNotEmpty) ('ASN', a.asn, true),
          if (a.org.isNotEmpty) (s.addressNetwork, a.org, latin(a.org)),
          if (a.country.isNotEmpty) (s.addressCountry, '${flagOf(a.countryCode)} ${a.country}'.trim(), latin(a.country)),
          if (place.isNotEmpty)
            latin('${a.city}${a.region}')
                ? (s.addressPlace, [a.city, a.region].where((p) => p.isNotEmpty).join(', '), true)
                : (s.addressPlace, place, false),
          if (lat != null && lon != null) (s.addressCoordinates, '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}', true),
        ];
        return Group(
          heading: s.exitAddress,
          children: [
            for (final (label, value, latin) in rows)
              GroupTile(
                title: label,
                chevron: false,
                trailing: Flexible(
                  child: SelectableText(
                    value,
                    textAlign: TextAlign.end,
                    textDirection: latin ? TextDirection.ltr : null,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The flag of a country by its two-letter code, in the regional letters
/// a phone draws as one; "" for a code that is not one.
String flagOf(String code) {
  if (!RegExp(r'^[A-Za-z]{2}$').hasMatch(code)) return '';
  return String.fromCharCodes([for (final c in code.toUpperCase().codeUnits) 0x1F1E6 + c - 0x41]);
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
