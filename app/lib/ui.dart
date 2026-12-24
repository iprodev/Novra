// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'strings.dart';

/// The space between a screen's edge and what is on it.
const pagePadding = EdgeInsets.symmetric(horizontal: 20);

/// Rows that belong together, on one card, with a few words above them
/// when they need a name.
class Group extends StatelessWidget {
  const Group({super.key, this.heading, required this.children});

  final String? heading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Text(heading!, style: theme.textTheme.labelLarge),
          ),
        Material(
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One row of a [Group]: what it is, a line on it, its value, and where a
/// tap goes.
class GroupTile extends StatelessWidget {
  const GroupTile({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.chevron = true,
    this.titleDirection,
    this.strong = false,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// What holding a finger on the row does, given where it was held: a
  /// menu shown there.
  final ValueChanged<Offset>? onLongPress;
  final bool chevron;

  /// The direction of the title where it is not the language's: a name
  /// written in Latin letters.
  final TextDirection? titleDirection;

  /// A title that is a name, set heavier.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LongPressAt(
      onLongPress: onLongPress,
      builder: (held) => InkWell(
      onTap: onTap,
      onLongPress: held,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: subtitle == null ? 52 : 60),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
          // The title takes what the value leaves, the value at most a
          // little over half the row: the value and the chevron stand
          // at the row's end, as in a row without a value.
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      textDirection: titleDirection,
                      style: strong ? theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700) : theme.textTheme.bodyLarge,
                    ),
                    if (subtitle != null) Text(subtitle!, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (value != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: Text(
                      value!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ?trailing,
              if (trailing == null && chevron && onTap != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: Icon(Icons.chevron_right, size: 20, color: scheme.outline),
                ),
            ],
          ),
          ),
        ),
      ),
      ),
    );
  }
}

/// Says where a finger was held: [builder] is given what its own long
/// press is to call, which calls [onLongPress] with the point the finger
/// went down at, for a menu to open there; nothing without [onLongPress].
class LongPressAt extends StatefulWidget {
  const LongPressAt({super.key, required this.onLongPress, required this.builder});

  final ValueChanged<Offset>? onLongPress;
  final Widget Function(VoidCallback? onLongPress) builder;

  @override
  State<LongPressAt> createState() => _LongPressAtState();
}

class _LongPressAtState extends State<LongPressAt> {
  Offset? _at;

  @override
  Widget build(BuildContext context) {
    final held = widget.onLongPress;
    if (held == null) return widget.builder(null);
    return Listener(
      onPointerDown: (e) => _at = e.position,
      child: widget.builder(() {
        final box = context.findRenderObject() as RenderBox?;
        held(_at ?? box?.localToGlobal(box.size.center(Offset.zero)) ?? Offset.zero);
      }),
    );
  }
}

/// Opens a menu of [items] where a finger was held, and gives what was
/// chosen.
Future<T?> menuAt<T>(BuildContext context, Offset at, List<PopupMenuEntry<T>> items) {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  return showMenu<T>(
    context: context,
    position: RelativeRect.fromRect(at & const Size(1, 1), Offset.zero & overlay.size),
    items: items,
  );
}

/// A row of a list in an order of the user's: a tap turns it on or off;
/// dragged by its handle, it goes elsewhere in the order.
class OrderRow extends StatelessWidget {
  const OrderRow({
    super.key,
    required this.id,
    required this.index,
    required this.name,
    required this.on,
    required this.onTap,
    this.enabled = true,
    this.found,
  });

  /// What its parts are found by.
  final Object id;
  final int index;
  final String name;
  final bool on;
  final bool enabled;
  final VoidCallback onTap;

  /// What was found of it, shown while it is on.
  final Widget? found;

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
            key: ValueKey('drag-$id'),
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
                key: ValueKey('on-$id'),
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
                      if (on && found != null) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: found),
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

/// A few words in a pill: what a rule does, or that a server is in use.
class Tag extends StatelessWidget {
  const Tag({super.key, required this.text, required this.color, required this.background});

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color, height: 1.6),
        ),
      ),
    );
  }
}

/// A screen of its own under another, with a way back.
class SubScreen extends StatelessWidget {
  const SubScreen({super.key, required this.title, required this.children, this.actions});

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: children,
        ),
      ),
    );
  }
}

/// Two or three choices side by side, one of them chosen: the routing's
/// simple and JSON, for instance.
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.options, required this.selected, required this.onChanged});

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final (value, label) in options)
              Expanded(
                child: Semantics(
                  selected: value == selected,
                  button: true,
                  child: Material(
                    color: value == selected ? scheme.surfaceContainerLowest : Colors.transparent,
                    elevation: value == selected ? 1 : 0,
                    shadowColor: scheme.shadow.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(11),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: () => onChanged(value),
                      child: SizedBox(
                        height: 40,
                        child: Center(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: value == selected ? FontWeight.w700 : FontWeight.w500,
                              color: value == selected ? scheme.primary : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Asks for a setting's text: several, one on each line, a [single] one, or
/// a [number]. What is wrong with it is said here, and it is not given until
/// it is right.
class EditDialog extends StatefulWidget {
  const EditDialog({super.key, required this.title, required this.help, required this.text, required this.wrong, this.single = false, this.number = false});

  final String title;
  final String help;
  final String text;
  final String? Function(String text) wrong;
  final bool single;
  final bool number;

  @override
  State<EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<EditDialog> {
  late final _field = TextEditingController(text: widget.text);
  String? _wrong;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() {
    final wrong = widget.wrong(_field.text);
    if (wrong == null) {
      Navigator.of(context).pop(_field.text);
    } else {
      setState(() => _wrong = wrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.help, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            TextField(
              controller: _field,
              autofocus: true,
              minLines: widget.number || widget.single ? 1 : 3,
              maxLines: widget.number || widget.single ? 1 : 6,
              keyboardType: widget.number ? TextInputType.number : (widget.single ? TextInputType.url : TextInputType.multiline),
              textDirection: TextDirection.ltr,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(errorText: _wrong, errorMaxLines: 3, border: const OutlineInputBorder()),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        FilledButton(key: const ValueKey('edit-save'), onPressed: _save, child: Text(s.save)),
      ],
    );
  }
}
