// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'control.dart';
import 'models.dart';
import 'state.dart';
import 'strings.dart';

/// Which of the phone's apps go through the tunnel: all of them, only
/// those chosen, or all but those chosen.
class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  late final Future<List<PhoneApp>> _apps = widget.state.control.apps();
  final _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final state = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(s.appsTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final mode = state.appsMode;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final m in AppsMode.values)
                  ListTile(
                    contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
                    leading: Icon(
                      m == mode ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: m == mode ? theme.colorScheme.primary : theme.colorScheme.outline,
                    ),
                    title: Text(s.appsMode(m)),
                    selected: m == mode,
                    onTap: () => state.setAppsMode(m),
                  ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 8),
                  child: Text(
                    [
                      if (mode == AppsMode.only && state.appsChosen.isEmpty) s.appsNoneChosen,
                      s.nextConnection,
                    ].join(' '),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                if (mode != AppsMode.all) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      controller: _filter,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: s.searchApps,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(child: _list(context, state)),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(BuildContext context, AppState state) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<List<PhoneApp>>(
      future: _apps,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(error is ControlError ? error.message : '$error', style: theme.textTheme.bodyMedium),
          );
        }
        final apps = snapshot.data;
        if (apps == null) return const Center(child: CircularProgressIndicator());
        final filter = _filter.text.trim().toLowerCase();
        final shown = [
          for (final app in apps)
            if (filter.isEmpty || app.name.toLowerCase().contains(filter) || app.package.contains(filter)) app,
        ];
        if (shown.isEmpty) {
          return Padding(padding: const EdgeInsets.all(24), child: Text(s.noApps, style: theme.textTheme.bodyMedium));
        }
        return ListView.builder(
          itemCount: shown.length,
          itemBuilder: (context, i) {
            final app = shown[i];
            final icon = app.icon;
            return CheckboxListTile(
              key: ValueKey(app.package),
              contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 12, 0),
              secondary: SizedBox.square(
                dimension: 36,
                child: icon == null
                    ? const Icon(Icons.android)
                    : Image.memory(icon, gaplessPlayback: true, errorBuilder: (_, _, _) => const Icon(Icons.android)),
              ),
              title: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              // The system's apps say what they carry; the others are
              // known by their package.
              subtitle: s.appHint(app.package) != null
                  ? Text(s.appHint(app.package)!, style: theme.textTheme.bodySmall)
                  : Text(
                      app.package,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall,
                    ),
              value: state.appsChosen.contains(app.package),
              onChanged: (on) => state.chooseApp(app.package, on ?? false),
            );
          },
        );
      },
    );
  }
}
