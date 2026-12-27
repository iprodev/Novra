// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'cdn.dart';
import 'cdn_start.dart';
import 'control.dart';
import 'dns.dart';
import 'firsts.dart';
import 'log.dart';
import 'models.dart';
import 'more_settings.dart';
import 'platform.dart';
import 'routing.dart';
import 'state.dart';
import 'strings.dart';
import 'ui.dart';
import 'warp_search.dart';

/// The settings, in groups: what is set most (the language, the routing
/// and its lists), how the connection is kept, the servers (pinging them,
/// the subscriptions, sharing the tunnel), and the rest.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  void _open(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Group(
              children: [
                GroupTile(
                  title: s.language,
                  value: state.language.isEmpty ? s.systemLanguage : S.languageNames[state.language] ?? state.language,
                  onTap: () => chooseLanguage(context, state),
                ),
                GroupTile(
                  title: s.appearance,
                  value: appearanceName(s, state.appearance),
                  onTap: () => chooseAppearance(context, state),
                ),
                GroupTile(
                  title: s.routing,
                  subtitle: s.routingSummary,
                  value: s.rulesCount(state.rules.length),
                  onTap: () => _open(context, RoutingScreen(state: state)),
                ),
                GroupTile(
                  title: s.geoFiles,
                  subtitle: s.geoFilesSummary,
                  onTap: () => _open(context, GeoFilesScreen(state: state)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Group(
              heading: s.connection,
              children: [
                if (onDesktop)
                  ListenableBuilder(
                    listenable: state,
                    builder: (context, _) => GroupTile(
                      key: const ValueKey('mode'),
                      title: s.connectionMode,
                      value: state.vpnMode ? s.modeVpn : s.modeProxy,
                      onTap: () => chooseMode(context, state),
                    ),
                  ),
                GroupTile(
                  title: s.waysHeading,
                  value: switch (state.waysMode) {
                    'one' => s.waysOne,
                    'split' => s.waysSplit,
                    _ => s.waysStandby,
                  },
                  onTap: () => _open(context, WaysScreen(state: state)),
                ),
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => GroupTile(
                    title: s.tunnelDns,
                    value: tunnelDnsName(s, state.tunnelDns),
                    onTap: () => _open(context, TunnelDnsScreen(state: state)),
                  ),
                ),
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => GroupTile(
                    title: s.ipVersion,
                    value: state.ipv4Only ? s.ipv4Only : s.ipv4And6,
                    onTap: () => chooseIpVersion(context, state),
                  ),
                ),
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => GroupTile(
                    title: s.keepTunnel,
                    subtitle: s.keepTunnelBody,
                    chevron: false,
                    trailing: Switch(value: state.keepsTunnel, onChanged: state.setKeepsTunnel),
                    onTap: () => state.setKeepsTunnel(!state.keepsTunnel),
                  ),
                ),
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => GroupTile(
                    title: s.sendReports,
                    subtitle: s.sendReportsBody,
                    chevron: false,
                    trailing: Switch(value: state.sendsReports, onChanged: state.setSendsReports),
                    onTap: () => state.setSendsReports(!state.sendsReports),
                  ),
                ),
                if (!onDesktop)
                  GroupTile(
                    title: s.alwaysOn,
                    subtitle: s.alwaysOnBody,
                    onTap: () => state.control.openVpnSettings(),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Group(
              heading: s.servers,
              children: [
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => GroupTile(
                    title: s.pingSettings,
                    value: s.secondsShort(state.pingSeconds),
                    onTap: () => _open(context, PingSettingsScreen(state: state)),
                  ),
                ),
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => GroupTile(
                    title: s.subscriptionsSettings,
                    subtitle: s.subscriptionsSettingsSummary,
                    onTap: () => _open(context, SubscriptionsSettingsScreen(state: state)),
                  ),
                ),
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => GroupTile(
                    title: s.share,
                    value: state.sharing ? s.on : s.off,
                    onTap: () => _open(context, ShareScreen(state: state)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Group(
              heading: s.more,
              children: [
                GroupTile(
                  title: s.advanced,
                  subtitle: s.advancedSummary,
                  onTap: () => _open(context, AdvancedScreen(state: state)),
                ),
                GroupTile(title: s.backup, subtitle: s.backupSummary, onTap: () => _open(context, BackupScreen(state: state))),
                GroupTile(title: s.reset, onTap: () => _open(context, ResetScreen(state: state))),
                GroupTile(title: s.log, onTap: () => _open(context, LogScreen(state: state))),
                GroupTile(
                  title: s.aboutAndUpdate,
                  value: state.appVersion,
                  onTap: () => _open(context, AboutScreen(state: state)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// How many ways to a Novra server carry the connection at once.
class WaysScreen extends StatelessWidget {
  const WaysScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        return SubScreen(
          title: s.waysHeading,
          children: [
            Text(s.waysBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'one', label: Text(s.waysOne)),
                ButtonSegment(value: 'standby', label: Text(s.waysStandby)),
                ButtonSegment(value: 'split', label: Text(s.waysSplit)),
              ],
              selected: {state.waysMode},
              onSelectionChanged: (chosen) => state.setWays(chosen.first, state.waysMost),
            ),
            const SizedBox(height: 10),
            Text(switch (state.waysMode) {
              'one' => s.waysOneBody,
              'split' => s.waysSplitBody,
              _ => s.waysStandbyBody,
            }, style: theme.textTheme.bodySmall),
            if (state.waysMode != 'one') ...[
              const SizedBox(height: 24),
              Text(s.waysMost, style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (final n in const [2, 3, 4]) ButtonSegment(value: n, label: Text(s.number('$n'))),
                ],
                selected: {state.waysMost},
                onSelectionChanged: (chosen) => state.setWays(state.waysMode, chosen.first),
              ),
            ],
            const SizedBox(height: 24),
            Text(s.lanesTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final n in const [1, 2, 3, 4]) ButtonSegment(value: n, label: Text(s.number('$n'))),
              ],
              selected: {state.waysLanes},
              onSelectionChanged: (chosen) => state.setLanes(chosen.first),
            ),
            const SizedBox(height: 10),
            Text(s.lanesBody, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.renewTitle, style: theme.textTheme.titleMedium),
              subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.renewBody, style: theme.textTheme.bodySmall)),
              value: state.waysRenew,
              onChanged: state.setRenew,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.learnTitle, style: theme.textTheme.titleMedium),
              subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.learnBody, style: theme.textTheme.bodySmall)),
              value: state.waysLearn,
              onChanged: state.setLearn,
            ),
            const SizedBox(height: 8),
            Group(
              children: [
                GroupTile(
                  key: const ValueKey('firsts'),
                  title: s.firstsTitle,
                  subtitle: state.firsts.isEmpty ? s.firstsFromServer : [for (final b in state.firsts) b.name].join(s.listSeparator),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FirstsScreen(state: state))),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.checkWaysTitle, style: theme.textTheme.titleMedium),
              subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.checkWaysBody, style: theme.textTheme.bodySmall)),
              value: state.waysCheck,
              onChanged: state.setCheck,
            ),
            // The phone's browser: the Android app's alone.
            if (!onDesktop)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.phoneBrowserTitle, style: theme.textTheme.titleMedium),
                subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.phoneBrowserBody, style: theme.textTheme.bodySmall)),
                value: state.waysBrowser,
                onChanged: state.setBrowser,
              ),
          ],
        );
      },
    );
  }
}

/// What few need: the DNS tunnel's resolvers, and the experiments.
class AdvancedScreen extends StatelessWidget {
  const AdvancedScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = S.of(context);
        final theme = Theme.of(context);
        return SubScreen(
          title: s.advanced,
          children: [
            Group(
              heading: s.dnsHeading,
              children: [
                GroupTile(
                  title: s.dnsTitle,
                  subtitle: s.dnsSummary(state.dnsResolvers.length, state.dnsMode == 'replace', state.dnsRecord),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DnsScreen(state: state))),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Group(
              heading: 'CDN',
              children: [
                GroupTile(
                  key: const ValueKey('clean-ips'),
                  title: s.cdnTitle,
                  subtitle: s.cdnSummary(state.cdnAddresses.length),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CdnScreen(state: state))),
                ),
                GroupTile(
                  key: const ValueKey('cdn-start'),
                  title: s.cdnStartTitle,
                  subtitle: state.cdnNames.isEmpty && state.cdnTtl == 0 && state.cdnSplit == 0 && state.cdnRecord == 0 && state.cdnForms.isEmpty ? s.dnsAuto : s.cdnFrom('user'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CdnStartScreen(state: state))),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Group(
              heading: 'WARP',
              children: [
                GroupTile(
                  key: const ValueKey('warp-search'),
                  title: s.warpSearchTitle,
                  subtitle: warpLists.every((list) => state.warpOwn(list).isEmpty) ? s.dnsAuto : s.cdnFrom('user'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WarpSearchScreen(state: state))),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Group(
              heading: s.experimental,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(s.masqueConnections, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 4),
                      Text(s.masqueConnectionsBody, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 12),
                      SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: [
                          for (final n in const [1, 2, 3, 4]) ButtonSegment(value: n, label: Text(s.number('$n'))),
                        ],
                        selected: {state.masqueConnections.clamp(1, 4)},
                        onSelectionChanged: (chosen) => state.setMasqueConnections(chosen.first),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// What Novra is, its versions, and whether there is a newer one.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return SubScreen(
      title: s.aboutAndUpdate,
      children: [
        Text(s.aboutBody, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Group(
          children: [
            GroupTile(title: s.version, value: state.appVersion, chevron: false),
            GroupTile(title: s.engine, value: state.version, chevron: false),
          ],
        ),
        const SizedBox(height: 12),
        _UpdateCheck(state: state),
        const SizedBox(height: 24),
        Group(
          heading: s.novraOnline,
          children: [
            for (final (icon, title, body, url) in [
              // The site shows itself in the visitor's language.
              (Icons.public, s.website, s.websiteBody, 'https://novragate.com'),
              (Icons.send_outlined, s.telegramChannel, s.telegramChannelBody, 'https://t.me/NovraApp'),
              (Icons.send_outlined, s.telegramGroup, s.telegramGroupBody, 'https://t.me/NovraSupport'),
            ])
              GroupTile(
                leading: Icon(icon, color: theme.colorScheme.primary),
                title: title,
                subtitle: '$body\n${url.replaceFirst('https://', '')}',
                onTap: () => state.control.openUrl(url),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(s.disclaimer, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// The languages, each by its own name, and the phone's.
Future<void> chooseLanguage(BuildContext context, AppState state) async {
  final s = S.of(context);
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(s.language),
      children: [
        RadioGroup<String>(
          groupValue: state.language,
          onChanged: (code) => Navigator.pop(context, code),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final code in ['', ...S.languageNames.keys])
                RadioListTile<String>(value: code, title: Text(code.isEmpty ? s.systemLanguage : S.languageNames[code]!)),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen != null) await state.setLanguage(chosen);
}

/// The look of the app, by its name.
String appearanceName(S s, String code) => switch (code) {
      'light' => s.appearanceLight,
      'dark' => s.appearanceDark,
      _ => s.appearanceSystem,
    };

/// The phone's look, light or dark.
Future<void> chooseAppearance(BuildContext context, AppState state) async {
  final s = S.of(context);
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(s.appearance),
      children: [
        RadioGroup<String>(
          groupValue: state.appearance,
          onChanged: (code) => Navigator.pop(context, code),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final code in ['', 'light', 'dark']) RadioListTile<String>(value: code, title: Text(appearanceName(s, code))),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen != null) await state.setAppearance(chosen);
}

/// Asks whether there is a newer release of the app, and offers it.
class _UpdateCheck extends StatefulWidget {
  const _UpdateCheck({required this.state});

  final AppState state;

  @override
  State<_UpdateCheck> createState() => _UpdateCheckState();
}

class _UpdateCheckState extends State<_UpdateCheck> {
  bool _asking = false;
  bool _asked = false;
  ({String version, String url})? _newer;
  String? _error;

  Future<void> _check() async {
    setState(() {
      _asking = true;
      _error = null;
    });
    try {
      final newer = await widget.state.newerApp();
      if (mounted) {
        setState(() {
          _newer = newer;
          _asked = true;
        });
      }
    } on ControlError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final newer = _newer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (newer != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(s.newVersion(newer.version), style: theme.textTheme.bodyLarge),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => widget.state.control.openUrl(newer.url),
            icon: const Icon(Icons.download),
            label: Text(s.getUpdate),
          ),
        ] else ...[
          TextButton.icon(
            onPressed: _asking ? null : _check,
            icon: _asking ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.system_update),
            label: Text(s.checkUpdate),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            )
          else if (_asked)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(s.upToDate, style: theme.textTheme.bodySmall),
            ),
        ],
      ],
    );
  }
}
