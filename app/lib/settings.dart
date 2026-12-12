// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'apps.dart';
import 'control.dart';
import 'dns.dart';
import 'models.dart';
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
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
            title: Text(s.countryDirect),
            subtitle: Text(
              '${state.directCountry.isEmpty ? s.off : s.countryName(state.directCountry)}\n${s.countryDirectBody}',
              style: theme.textTheme.bodySmall,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => chooseCountry(context, state),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
            title: Text(s.localDirect),
            subtitle: Text(s.localDirectBody, style: theme.textTheme.bodySmall),
            value: state.directs('private'),
            onChanged: (on) => state.setDirect('private', on),
          ),
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
            title: Text(s.importXray),
            subtitle: Text(state.ruleCount > 0 ? s.rulesInUse(state.ruleCount) : s.importXrayBody, style: theme.textTheme.bodySmall),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => XrayScreen(state: state))),
          ),
          if (state.ruleCount > 0)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(onPressed: state.removeRules, child: Text(s.removeRules)),
              ),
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
          heading(s.dnsHeading),
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
            title: Text(s.dnsTitle),
            subtitle: Text(
              s.dnsSummary(state.dnsResolvers.length, state.dnsMode == 'replace', state.dnsRecord),
              style: theme.textTheme.bodySmall,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DnsScreen(state: state))),
          ),
          heading(s.waysHeading),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 0),
            child: Text(s.waysBody, style: theme.textTheme.bodySmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'one', label: Text(s.waysOne)),
                ButtonSegment(value: 'standby', label: Text(s.waysStandby)),
                ButtonSegment(value: 'split', label: Text(s.waysSplit)),
              ],
              selected: {state.waysMode},
              onSelectionChanged: (chosen) => state.setWays(chosen.first, state.waysMost),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 4),
            child: Text(switch (state.waysMode) {
              'one' => s.waysOneBody,
              'split' => s.waysSplitBody,
              _ => s.waysStandbyBody,
            }, style: theme.textTheme.bodySmall),
          ),
          if (state.waysMode != 'one') ...[
            ListTile(contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 0), title: Text(s.waysMost)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (final n in const [2, 3, 4]) ButtonSegment(value: n, label: Text(s.number('$n'))),
                ],
                selected: {state.waysMost},
                onSelectionChanged: (chosen) => state.setWays(state.waysMode, chosen.first),
              ),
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
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 4, 16, 4),
            title: Text(state.language.isEmpty ? s.systemLanguage : S.languageNames[state.language] ?? state.language),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => chooseLanguage(context, state),
          ),
          heading(s.about),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
            child: Text(s.aboutBody, style: theme.textTheme.bodyMedium),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
            child: Text('${s.version}: ${state.appVersion}\n${s.engine}: ${state.version}', style: theme.textTheme.bodySmall),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: _UpdateCheck(state: state),
          ),
        ],
      ),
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

/// The country whose destinations are reached directly: none, one of
/// those where the internet is censored, or another by its code.
Future<void> chooseCountry(BuildContext context, AppState state) async {
  final s = S.of(context);
  const other = '*';
  final current = state.directCountry;
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(s.countryDirect),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (code) => Navigator.pop(context, code),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final code in ['', ...countries, if (current.isNotEmpty && !countries.contains(current)) current, other])
                RadioListTile<String>(
                  value: code,
                  title: Text(switch (code) {
                    '' => s.off,
                    '*' => s.otherCountry,
                    _ => s.countryName(code),
                  }),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen == null || !context.mounted) return;
  if (chosen != other) {
    await state.setDirectCountry(chosen);
    return;
  }
  final code = await showDialog<String>(
    context: context,
    builder: (_) => _CountryCodeDialog(state: state),
  );
  if (code != null) await state.setDirectCountry(code);
}

/// A country by its two-letter code, as the engine knows it.
class _CountryCodeDialog extends StatefulWidget {
  const _CountryCodeDialog({required this.state});

  final AppState state;

  @override
  State<_CountryCodeDialog> createState() => _CountryCodeDialogState();
}

class _CountryCodeDialogState extends State<_CountryCodeDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    final s = S.of(context);
    final code = _text.text.trim().toLowerCase();
    try {
      await widget.state.loadCountries();
    } catch (_) {
      // Without the engine's list, what looks like a code is taken; the
      // engine refuses a list it does not have.
    }
    final known = widget.state.engineCountries;
    if (!RegExp(r'^[a-z]{2}$').hasMatch(code) || (known.isNotEmpty && !known.contains(code))) {
      setState(() => _error = s.noSuchCountry);
      return;
    }
    if (mounted) Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.otherCountry),
      content: TextField(
        controller: _text,
        autofocus: true,
        textDirection: TextDirection.ltr,
        maxLength: 2,
        decoration: InputDecoration(hintText: s.countryCodeHint, errorText: _error, border: const OutlineInputBorder()),
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        TextButton(onPressed: _done, child: Text(s.save)),
      ],
    );
  }
}

/// An Xray routing pasted in, each of its outbounds that go through a
/// tunnel given a profile, and imported.
class XrayScreen extends StatefulWidget {
  const XrayScreen({super.key, required this.state});

  final AppState state;

  @override
  State<XrayScreen> createState() => _XrayScreenState();
}

class _XrayScreenState extends State<XrayScreen> {
  final _text = TextEditingController();
  List<String> _tags = const [];
  final Map<String, String> _through = {};
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _changed(String text) {
    final tags = xrayTunnelTags(text);
    setState(() {
      _tags = tags;
      _through.removeWhere((tag, _) => !tags.contains(tag));
      _error = null;
    });
  }

  Future<void> _import() async {
    final s = S.of(context);
    setState(() => _busy = true);
    try {
      final outbounds = {
        for (final e in _through.entries)
          if (e.value.isNotEmpty) e.key: e.value,
      };
      final result = await widget.state.importXray(_text.text, outbounds: outbounds, apply: true);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(s.rulesImported(result.rules)),
          content: result.warnings.isEmpty
              ? Text(s.nextConnection)
              : SingleChildScrollView(
                  child: Text(
                    '${s.differently}\n\n${result.warnings.map((w) => '• $w').join('\n')}\n\n${s.nextConnection}',
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
        ),
      );
      if (mounted) Navigator.pop(context);
    } on ControlError catch (e) {
      setState(() => _error = e.message.isEmpty ? s.notXray : '${s.notXray}\n${e.message}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final profiles = widget.state.profiles;
    return Scaffold(
      appBar: AppBar(title: Text(s.importXray)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(s.importXrayBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            textDirection: TextDirection.ltr,
            minLines: 6,
            maxLines: 14,
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            decoration: InputDecoration(hintText: s.xrayHint, errorText: _error, errorMaxLines: 6, border: const OutlineInputBorder()),
            onChanged: _changed,
          ),
          for (final tag in _tags) ...[
            const SizedBox(height: 16),
            Text(s.xrayOutbound(tag), style: theme.textTheme.titleSmall),
            DropdownButton<String>(
              isExpanded: true,
              value: _through[tag] ?? '',
              items: [
                DropdownMenuItem(value: '', child: Text(s.connectedProfile)),
                for (final p in profiles) DropdownMenuItem(value: p.id, child: Text(p.name.isEmpty ? p.id : p.name)),
              ],
              onChanged: (id) => setState(() => _through[tag] = id ?? ''),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: _busy || _text.text.trim().isEmpty ? null : _import, child: Text(s.importNow)),
        ],
      ),
    );
  }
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
