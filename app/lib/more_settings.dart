// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'platform.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';

/// Resolvers the names applications ask for can be looked up at through
/// the tunnel, by the name they are known by.
const tunnelDnsPresets = <(String, List<String>)>[
  ('Cloudflare + Google', ['https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query']),
  ('Cloudflare (DoH)', ['https://1.1.1.1/dns-query', 'https://1.0.0.1/dns-query']),
  ('Cloudflare (DoT)', ['tls://1.1.1.1', 'tls://1.0.0.1']),
  ('Cloudflare (DoU)', ['udp://1.1.1.1', 'udp://1.0.0.1']),
  ('Cloudflare (TCP)', ['tcp://1.1.1.1', 'tcp://1.0.0.1']),
  ('Cloudflare (IPv6)', ['https://[2606:4700:4700::1111]/dns-query', 'https://[2606:4700:4700::1001]/dns-query']),
  ('Google (DoH)', ['https://8.8.8.8/dns-query', 'https://8.8.4.4/dns-query']),
  ('Google (DoT)', ['tls://8.8.8.8', 'tls://8.8.4.4']),
  ('Google (DoU)', ['udp://8.8.8.8', 'udp://8.8.4.4']),
  ('Google (TCP)', ['tcp://8.8.8.8', 'tcp://8.8.4.4']),
  ('Google (IPv6)', ['https://[2001:4860:4860::8888]/dns-query', 'https://[2001:4860:4860::8844]/dns-query']),
  ('Quad9 (DoH)', ['https://9.9.9.9/dns-query', 'https://149.112.112.112/dns-query']),
  ('AdGuard (DoH)', ['https://94.140.14.14/dns-query', 'https://94.140.15.15/dns-query']),
];

/// The name of the resolvers set: a preset's, the default's, or the user's
/// own.
String tunnelDnsName(S s, List<String> resolvers) {
  if (resolvers.isEmpty) return s.byDefault;
  for (final (name, list) in tunnelDnsPresets) {
    if (list.length == resolvers.length && [for (var i = 0; i < list.length; i++) list[i] == resolvers[i]].every((x) => x)) return name;
  }
  return s.dnsOwn;
}

/// The resolvers names are looked up at through the tunnel: one of the
/// known ones, or the user's own, one a line.
class TunnelDnsScreen extends StatefulWidget {
  const TunnelDnsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<TunnelDnsScreen> createState() => _TunnelDnsScreenState();
}

class _TunnelDnsScreenState extends State<TunnelDnsScreen> {
  late final _own = TextEditingController(text: widget.state.tunnelDns.join('\n'));
  String? _error;

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  Future<void> _set(List<String> resolvers) async {
    setState(() => _error = null);
    try {
      await widget.state.setTunnelDns(resolvers);
      _own.text = widget.state.tunnelDns.join('\n');
    } on ControlError catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final current = tunnelDnsName(s, widget.state.tunnelDns);
        return SubScreen(
          title: s.tunnelDns,
          children: [
            Text(s.tunnelDnsBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            Group(
              children: [
                RadioGroup<String>(
                  groupValue: current,
                  onChanged: (name) {
                    for (final (n, list) in tunnelDnsPresets) {
                      if (n == name) _set(list);
                    }
                  },
                  child: Column(
                    children: [
                      for (final (name, list) in tunnelDnsPresets)
                        RadioListTile<String>(
                          value: name,
                          title: Text(name, textDirection: TextDirection.ltr),
                          subtitle: Text(list.join('  '), textDirection: TextDirection.ltr, style: theme.textTheme.bodySmall),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(s.dnsOwn, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _own,
              textDirection: TextDirection.ltr,
              minLines: 2,
              maxLines: 6,
              style: theme.textTheme.bodySmall,
              decoration: InputDecoration(hintText: s.dnsOwnHint, helperText: s.dnsOwnHelp, helperMaxLines: 4, errorText: _error, errorMaxLines: 4, border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => _set([for (final l in _own.text.split(RegExp(r'[\s,]+'))) if (l.trim().isNotEmpty) l.trim()]),
                  child: Text(s.save),
                ),
                const SizedBox(width: 8),
                TextButton(onPressed: () => _set(const []), child: Text(s.byDefault)),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// IPv4 alone through the tunnel, or IPv6 too.
Future<void> chooseIpVersion(BuildContext context, AppState state) async {
  final s = S.of(context);
  final chosen = await showDialog<bool>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(s.ipVersion),
      children: [
        RadioGroup<bool>(
          groupValue: state.ipv4Only,
          onChanged: (v) => Navigator.pop(context, v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<bool>(value: false, title: Text(s.ipv4And6)),
              RadioListTile<bool>(value: true, title: Text(s.ipv4Only), subtitle: Text(s.ipv4OnlyBody)),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen != null) await state.setIpv4Only(chosen);
}

/// Asks how the computer's programs reach the tunnel: all of them through
/// the tunnel device (VPN), or through the proxy.
Future<void> chooseMode(BuildContext context, AppState state) async {
  final s = S.of(context);
  final chosen = await showDialog<bool>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(s.connectionMode),
      children: [
        RadioGroup<bool>(
          groupValue: state.vpnMode,
          onChanged: (v) => Navigator.pop(context, v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<bool>(value: true, title: Text(s.modeVpn), subtitle: Text(s.modeVpnBody)),
              RadioListTile<bool>(value: false, title: Text(s.modeProxy), subtitle: Text(s.modeProxyBody)),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen != null && chosen != state.vpnMode) await state.setVpnMode(chosen);
}

/// How servers are pinged: how long each may take, how many at once, and
/// the page asked for through each.
class PingSettingsScreen extends StatefulWidget {
  const PingSettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<PingSettingsScreen> createState() => _PingSettingsScreenState();
}

class _PingSettingsScreenState extends State<PingSettingsScreen> {
  late final _url = TextEditingController(text: widget.state.pingUrl);

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final state = widget.state;
        return SubScreen(
          title: s.pingSettings,
          children: [
            Text(s.pingBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            Text(s.pingWait, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [for (final n in const [2, 3, 5, 10]) ButtonSegment(value: n, label: Text(s.secondsShort(n)))],
              selected: {state.pingSeconds},
              onSelectionChanged: (chosen) => state.setPing(seconds: chosen.first),
            ),
            const SizedBox(height: 20),
            Text(s.pingTogether, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [for (final n in const [1, 2, 4, 8]) ButtonSegment(value: n, label: Text(s.number('$n')))],
              selected: {state.pingParallel},
              onSelectionChanged: (chosen) => state.setPing(parallel: chosen.first),
            ),
            const SizedBox(height: 20),
            Text(s.pingPage, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            TextField(
              controller: _url,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.url,
              style: theme.textTheme.bodySmall,
              decoration: InputDecoration(
                hintText: 'http://connectivitycheck.gstatic.com/generate_204',
                helperText: s.pingPageHelp,
                helperMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (v) => state.setPing(url: v),
              onTapOutside: (_) => state.setPing(url: _url.text),
            ),
          ],
        );
      },
    );
  }
}

/// How subscriptions are fetched: when the app opens, and by what name
/// the app gives the page.
class SubscriptionsSettingsScreen extends StatefulWidget {
  const SubscriptionsSettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SubscriptionsSettingsScreen> createState() => _SubscriptionsSettingsScreenState();
}

class _SubscriptionsSettingsScreenState extends State<SubscriptionsSettingsScreen> {
  /// What other clients call themselves, which some pages answer by.
  static const agents = ['', 'v2rayNG/1.10.0', 'Hiddify/2.5.7', 'Streisand/1.6', 'sing-box/1.11.0', 'clash.meta'];

  late final _own = TextEditingController(text: agents.contains(widget.state.userAgent) ? '' : widget.state.userAgent);

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final state = widget.state;
        final own = !agents.contains(state.userAgent);
        return SubScreen(
          title: s.subscriptionsSettings,
          children: [
            Group(
              children: [
                GroupTile(
                  title: s.updateOnOpen,
                  subtitle: s.updateOnOpenBody,
                  chevron: false,
                  trailing: Switch(value: state.updateOnOpen, onChanged: (v) => state.setSubscriptions(onOpen: v)),
                  onTap: () => state.setSubscriptions(onOpen: !state.updateOnOpen),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(s.userAgent, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(s.userAgentBody, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Group(
              children: [
                RadioGroup<String>(
                  groupValue: own ? '*' : state.userAgent,
                  onChanged: (agent) {
                    if (agent == '*') {
                      if (_own.text.trim().isNotEmpty) state.setSubscriptions(agent: _own.text);
                    } else if (agent != null) {
                      state.setSubscriptions(agent: agent);
                    }
                  },
                  child: Column(
                    children: [
                      for (final agent in agents)
                        RadioListTile<String>(
                          value: agent,
                          title: Text(agent.isEmpty ? 'Novra' : agent, textDirection: TextDirection.ltr),
                          subtitle: agent.isEmpty ? Text(s.byDefault) : null,
                        ),
                      RadioListTile<String>(value: '*', title: Text(s.userAgentOwn)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _own,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.bodySmall,
              decoration: InputDecoration(hintText: 'MyClient/1.0', labelText: s.userAgentOwn, border: const OutlineInputBorder()),
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) state.setSubscriptions(agent: v);
              },
            ),
          ],
        );
      },
    );
  }
}

/// Sharing the tunnel with the devices around: on this phone's Wi-Fi, or
/// on the hotspot it makes, through proxies with a name and password.
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  List<String> _addresses = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    try {
      final addresses = await widget.state.control.addresses();
      if (mounted) setState(() => _addresses = addresses);
    } catch (_) {
      // Without them, the ports and the password are still said.
    }
  }

  Future<void> _set(bool on, {bool newPassword = false}) async {
    setState(() => _error = null);
    try {
      await widget.state.setSharing(on, newPassword: newPassword);
    } on ControlError catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        final state = widget.state;
        final ports = AppState.sharePorts;
        Widget copyable(String title, String value) => GroupTile(
              title: title,
              chevron: false,
              trailing: Flexible(child: Text(value, textAlign: TextAlign.end, textDirection: TextDirection.ltr, style: theme.textTheme.bodyMedium)),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: value));
                messenger.showSnackBar(SnackBar(content: Text(s.copied)));
              },
            );
        return SubScreen(
          title: s.share,
          children: [
            Text(s.shareBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            Group(
              children: [
                GroupTile(
                  title: s.share,
                  chevron: false,
                  trailing: Switch(value: state.sharing, onChanged: _set),
                  onTap: () => _set(!state.sharing),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            ],
            if (state.sharing) ...[
              const SizedBox(height: 20),
              Group(
                heading: s.shareWhere,
                children: [
                  if (_addresses.isEmpty) GroupTile(title: s.shareNoNetwork, chevron: false),
                  for (final a in _addresses) copyable(a.split(' ').skip(1).join(' '), a.split(' ').first),
                  copyable('SOCKS5', '${ports.socks5}'),
                  copyable('HTTP', '${ports.http}'),
                  copyable(s.userName, state.shareUser),
                  copyable(s.password, state.sharePassword),
                ],
              ),
              const SizedBox(height: 8),
              Text(s.shareNext, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(onPressed: () => _set(true, newPassword: true), icon: const Icon(Icons.password), label: Text(s.newPassword)),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// A backup of the servers, the pages they came from and the settings, to
/// keep or to take to another phone; and taking one.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.state});

  final AppState state;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  Future<void> _run(Future<String?> Function() work) async {
    final messenger = ScaffoldMessenger.of(context);
    final noFiles = S.of(context).noFiles;
    setState(() => _busy = true);
    try {
      final said = await work();
      if (said != null) messenger.showSnackBar(SnackBar(content: Text(said)));
    } on ControlError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.code == ControlError.noFiles ? noFiles : e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _take() => _run(() async {
        final s = S.of(context);
        final text = await widget.state.control.openFile();
        if (text == null || !mounted) return null;
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(s.importBackup),
            children: [
              SimpleDialogOption(onPressed: () => Navigator.pop(context, false), child: Text(s.backupBeside)),
              SimpleDialogOption(onPressed: () => Navigator.pop(context, true), child: Text(s.backupInPlace)),
            ],
          ),
        );
        if (replace == null) return null;
        final n = await widget.state.importBackup(text, replace: replace);
        return s.backupTaken(n);
      });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SubScreen(
      title: s.backup,
      children: [
        Text(s.backupBody, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Group(
          children: [
            GroupTile(
              leading: Icon(Icons.save_alt, color: scheme.primary),
              title: s.exportBackup,
              subtitle: onDesktop ? s.savedInDownloads : null,
              chevron: false,
              onTap: _busy ? null : () => _run(() async => await widget.state.exportBackup() ? s.backupSaved : null),
            ),
            GroupTile(
              leading: Icon(Icons.upload_file, color: scheme.primary),
              title: s.importBackup,
              chevron: false,
              onTap: _busy ? null : _take,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(s.backupSecret, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Putting things back as they were: the servers, the routing, its lists,
/// the DNS.
class ResetScreen extends StatelessWidget {
  const ResetScreen({super.key, required this.state});

  final AppState state;

  Future<void> _ask(BuildContext context, String question, Future<void> Function() reset) async {
    final s = S.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.reset)),
        ],
      ),
    );
    if (sure != true) return;
    try {
      await reset();
      messenger.showSnackBar(SnackBar(content: Text(s.resetDone)));
    } on ControlError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return SubScreen(
      title: s.reset,
      children: [
        Text(s.resetBody, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Group(
          children: [
            GroupTile(
              title: s.resetServers,
              subtitle: s.resetServersBody,
              chevron: false,
              onTap: () => _ask(context, s.resetServersQuestion, state.deleteAllServers),
            ),
            GroupTile(
              title: s.resetRouting,
              subtitle: s.resetRoutingBody,
              chevron: false,
              onTap: () => _ask(context, s.resetRoutingQuestion, state.resetRouting),
            ),
            GroupTile(
              title: s.resetGeo,
              subtitle: s.resetGeoBody,
              chevron: false,
              onTap: () => _ask(context, s.resetGeoQuestion, state.resetGeo),
            ),
            GroupTile(
              title: s.resetDns,
              subtitle: s.resetDnsBody,
              chevron: false,
              onTap: () => _ask(context, s.resetDnsQuestion, state.resetDns),
            ),
          ],
        ),
      ],
    );
  }
}

/// The routing's lists of sites and of addresses: built in or downloaded,
/// and when; downloading them again.
class GeoFilesScreen extends StatefulWidget {
  const GeoFilesScreen({super.key, required this.state});

  final AppState state;

  @override
  State<GeoFilesScreen> createState() => _GeoFilesScreenState();
}

class _GeoFilesScreenState extends State<GeoFilesScreen> {
  List<GeoFile>? _files;
  String _updating = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final files = await widget.state.geoFiles();
      if (mounted) setState(() => _files = files);
    } on ControlError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _update(String kind) async {
    setState(() {
      _updating = kind.isEmpty ? '*' : kind;
      _error = null;
    });
    try {
      await widget.state.updateGeo(kind);
      await _read();
    } on ControlError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _updating = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final files = _files;
    return SubScreen(
      title: s.geoFiles,
      children: [
        Text(s.geoFilesBody, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        if (files == null && _error == null) const Center(child: CircularProgressIndicator()),
        if (files != null)
          Group(
            children: [
              for (final f in files)
                GroupTile(
                  title: f.kind == 'geoip' ? s.geoAddresses : s.geoSites,
                  subtitle: [
                    f.builtIn ? s.geoBuiltIn : s.geoDownloaded(s.date(f.modified?.toLocal() ?? DateTime.now())),
                    s.geoLists(f.tags),
                    s.amount(f.size),
                  ].join(s.listSeparator),
                  chevron: false,
                  trailing: _updating == f.kind || _updating == '*'
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : IconButton(tooltip: s.updateNow, onPressed: _updating.isEmpty ? () => _update(f.kind) : null, icon: const Icon(Icons.download)),
                ),
            ],
          ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.tonalIcon(
            onPressed: _updating.isEmpty ? () => _update('') : null,
            icon: const Icon(Icons.download),
            label: Text(s.geoUpdateBoth),
          ),
        ),
        const SizedBox(height: 8),
        Text(s.geoNext, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
