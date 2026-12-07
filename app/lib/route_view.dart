// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// How a route is drawn.
enum RouteMode {
  /// Nothing runs on it: this is the way that would be taken.
  planned,

  /// Something is on its way up.
  progress,

  /// Traffic runs.
  open,

  /// It did not work.
  broken,
}

/// The way from this phone to the internet, drawn as a line with a stop
/// for each stage it passes: the phone at the bottom, the internet at the
/// top. It is the one picture in the app, and it is the chain as it is.
class RouteView extends StatefulWidget {
  const RouteView({super.key, required this.stops, required this.mode});

  /// The stops, top down: the first is the internet, the last this phone.
  final List<String> stops;
  final RouteMode mode;

  static const stopHeight = 56.0;

  @override
  State<RouteView> createState() => _RouteViewState();
}

class _RouteViewState extends State<RouteView> with SingleTickerProviderStateMixin {
  late final AnimationController _travel = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(RouteView old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.mode == RouteMode.progress) {
      if (!_travel.isAnimating) _travel.repeat();
    } else {
      _travel.stop();
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signal = Signal.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Where motion is to be kept down, the route says the same by colour.
    final still = MediaQuery.of(context).disableAnimations;
    final color = switch (widget.mode) {
      RouteMode.planned => signal.quiet,
      RouteMode.progress => signal.progress,
      RouteMode.open => signal.connected,
      RouteMode.broken => signal.failure,
    };
    final ends = text.bodyMedium?.copyWith(color: scheme.onSurface.withValues(alpha: 0.62));
    final stages = text.titleMedium?.copyWith(
      color: widget.mode == RouteMode.planned ? scheme.onSurface.withValues(alpha: 0.62) : scheme.onSurface,
    );
    return Semantics(
      label: widget.stops.reversed.join(', '),
      excludeSemantics: true,
      child: CustomPaint(
        painter: _RailPainter(
          stops: widget.stops.length,
          mode: widget.mode,
          color: color,
          quiet: signal.quiet,
          page: scheme.surface,
          rtl: rtl,
          travel: still ? null : _travel,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 44),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < widget.stops.length; i++)
                SizedBox(
                  height: RouteView.stopHeight,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      widget.stops[i],
                      style: i == 0 || i == widget.stops.length - 1 ? ends : stages,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({
    required this.stops,
    required this.mode,
    required this.color,
    required this.quiet,
    required this.page,
    required this.rtl,
    required this.travel,
  }) : super(repaint: travel);

  final int stops;
  final RouteMode mode;
  final Color color;
  final Color quiet;
  final Color page;
  final bool rtl;
  final Animation<double>? travel;

  @override
  void paint(Canvas canvas, Size size) {
    if (stops < 2) return;
    const inset = 14.0;
    final x = rtl ? size.width - inset : inset;
    double y(int stop) => stop * RouteView.stopHeight + RouteView.stopHeight / 2;
    final top = y(0);
    final bottom = y(stops - 1);

    // The rail. A way nothing runs on is drawn in pieces.
    final running = mode == RouteMode.open;
    final rail = Paint()
      ..color = running ? color : quiet
      ..strokeWidth = running ? 4 : 2
      ..strokeCap = StrokeCap.round;
    if (running || mode == RouteMode.progress) {
      canvas.drawLine(Offset(x, top), Offset(x, bottom), rail);
    } else {
      for (var at = top; at < bottom; at += 10) {
        canvas.drawLine(Offset(x, at), Offset(x, (at + 4).clamp(top, bottom)), rail);
      }
    }

    // The stops: filled where traffic runs, rings otherwise.
    final ring = Paint()
      ..color = mode == RouteMode.planned ? quiet : color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final fill = Paint()..color = running ? color : page;
    for (var i = 0; i < stops; i++) {
      final end = i == 0 || i == stops - 1;
      final radius = end ? 7.0 : 5.5;
      canvas.drawCircle(Offset(x, y(i)), radius, fill);
      canvas.drawCircle(Offset(x, y(i)), radius, ring);
    }

    // On its way: a light that goes from the phone up to the internet.
    final t = travel?.value;
    if (mode == RouteMode.progress && t != null) {
      final at = bottom - (bottom - top) * Curves.easeInOut.transform(t);
      canvas.drawCircle(Offset(x, at), 9, Paint()..color = color.withValues(alpha: 0.25));
      canvas.drawCircle(Offset(x, at), 5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.stops != stops || old.mode != mode || old.color != color || old.quiet != quiet || old.rtl != rtl || old.page != page;
}
