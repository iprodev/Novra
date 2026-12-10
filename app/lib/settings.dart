// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'apps.dart';
import 'platform.dart';
import 'state.dart';
import 'strings.dart';

/// What goes through the tunnel, the language, and what Novra is.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 4),
          child: Text(text, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
        );
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        children: [
          heading(s.routing),
          SwitchListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
            title: Text(s.iranDirect),
            subtitle: Text(s.iranDirectBody, style: theme.textTheme.bodySmall),
            value: state.directs('iran'),
            onChanged: (on) => state.setDirect('iran', on),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
            title: Text(s.localDirect),
            subtitle: Text(s.localDirectBody, style: theme.textTheme.bodySmall),
            value: state.directs('private'),
            onChanged: (on) => state.setDirect('private', on),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 0),
            child: Text(s.nextConnection, style: theme.textTheme.bodySmall),
          ),
          // On a phone the tunnel is the app's, and it can leave apps out
          // of it; on a computer it is the system's.
          if (!onDesktop) ...[
            heading(s.apps),
            ListTile(
              contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
              title: Text(s.appsTitle),
              subtitle: Text(s.appsSummary(state.appsMode, state.appsChosen.length), style: theme.textTheme.bodySmall),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppsScreen(state: state))),
            ),
          ],
          heading(s.experimental),
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 0),
            title: Text(s.masqueConnections),
            subtitle: Text(s.masqueConnectionsBody, style: theme.textTheme.bodySmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final n in const [1, 2, 3, 4]) ButtonSegment(value: n, label: Text(s.number('$n'))),
              ],
              selected: {state.masqueConnections.clamp(1, 4)},
              onSelectionChanged: (chosen) => state.setMasqueConnections(chosen.first),
            ),
          ),
          heading(s.language),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: 'fa', label: Text('فارسی')),
                const ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: '', label: Text(s.systemLanguage)),
              ],
              selected: {state.language},
              onSelectionChanged: (chosen) => state.setLanguage(chosen.first),
            ),
          ),
          heading(s.about),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
            child: Text(s.aboutBody, style: theme.textTheme.bodyMedium),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
            child: Text('${s.version}: ${state.appVersion}\n${s.engine}: ${state.version}', style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
