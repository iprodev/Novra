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

    // The way: the chain in use when there is one; while connecting, the
    // one being tried; otherwise the first way the chosen profile would
    // try.
    final connecting = status.state == EngineState.connecting || status.state == EngineState.reconnecting;
    final trying = connecting ? status.trying : const <String>[];
    final stages = status.chain.isNotEmpty
        ? stagesOf(status.chain)
        : trying.isNotEmpty
            ? stagesOf(trying.first)
            : (profile != null && profile.chains.isNotEmpty ? profile.chains.first : const <String>[]);
    final mode = switch (status.state) {
      EngineState.connected => RouteMode.open,
      EngineState.connecting || EngineState.reconnecting || EngineState.disconnecting => RouteMode.progress,
      EngineState.failed => RouteMode.broken,
      EngineState.idle => RouteMode.planned,
    };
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
              if (status.state == EngineState.failed || status.state == EngineState.reconnecting)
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
              if (status.state == EngineState.connected) _Counters(status: status),
              if (trying.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(s.alsoTrying(trying.length - 1), style: theme.textTheme.bodyMedium),
                ),
              const SizedBox(height: 20),
              Expanded(
                child: stages.isEmpty
                    ? const SizedBox.shrink()
                    : SingleChildScrollView(
                        child: RouteView(
                          stops: [s.internet, for (final stage in stages) s.stage(stage), s.thisPhone],
                          mode: mode,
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

class _Counters extends StatelessWidget {
  const _Counters({required this.status});

  final EngineStatus status;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    final parts = [
      '${s.sent} ${s.bytes(status.sent)}',
      '${s.received} ${s.bytes(status.received)}',
      if (status.direct > 0) s.direct(s.number('${status.direct}')),
      if (status.blocked > 0) s.blocked(s.number('${status.blocked}')),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(spacing: 16, runSpacing: 2, children: [for (final part in parts) Text(part, style: style)]),
    );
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
