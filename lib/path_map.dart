import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'habit_store.dart';
import 'l10n/app_localizations.dart';
import 'theme.dart';

/// Duolingo tarzı, aşağıdan yukarı ilerleyen gün yolu.
/// En altta 1. gün, bugün ortada; üstte kilitli gelecek günler.
class PathMap extends StatefulWidget {
  const PathMap({
    super.key,
    required this.start,
    required this.today,
    required this.diet,
    required this.workout,
    this.futureDays = 21,
  });

  final DateTime start;
  final DateTime today;
  final Set<String> diet;
  final Set<String> workout;
  final int futureDays;

  static const itemHeight = 120.0;

  @override
  State<PathMap> createState() => _PathMapState();
}

class _PathMapState extends State<PathMap> with SingleTickerProviderStateMixin {
  late final ScrollController _scroll;
  late final AnimationController _bounce;

  int get _todayIndex => daysBetween(widget.start, widget.today);

  @override
  void initState() {
    super.initState();
    // Bugünkü düğüm ekranın alt üçte birinde görünsün.
    _scroll = ScrollController(
      initialScrollOffset:
          math.max(0, _todayIndex * PathMap.itemHeight - 160),
    );
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _bounce.dispose();
    super.dispose();
  }

  /// Zikzak yol için yatay konum (-1..1).
  static double _wave(int i) => math.sin(i * math.pi / 4);

  _DayState _state(int i) {
    final day = DateTime(
        widget.start.year, widget.start.month, widget.start.day + i);
    if (i > _todayIndex) return _DayState(day, future: true);
    final k = dayKey(day);
    return _DayState(day,
        diet: widget.diet.contains(k), workout: widget.workout.contains(k));
  }

  @override
  Widget build(BuildContext context) {
    final count = _todayIndex + 1 + widget.futureDays;
    return LayoutBuilder(builder: (context, box) {
      final amp = box.maxWidth * 0.22;
      return ListView.builder(
        key: const ValueKey('path_map'),
        controller: _scroll,
        reverse: true, // 0. indeks en altta
        padding: const EdgeInsets.only(top: 40, bottom: 24),
        itemExtent: PathMap.itemHeight,
        itemCount: count,
        itemBuilder: (context, i) {
          final s = _state(i);
          final next = i + 1 < count ? _state(i + 1) : null;
          return _PathNode(
            index: i,
            state: s,
            isToday: i == _todayIndex,
            isLast: i == count - 1,
            x: box.maxWidth / 2 + _wave(i) * amp,
            nextX: box.maxWidth / 2 + _wave(i + 1) * amp,
            segmentDone: !s.future && next != null && !next.future &&
                s.any && next.any,
            bounce: _bounce,
          );
        },
      );
    });
  }
}

class _DayState {
  _DayState(this.day,
      {this.diet = false, this.workout = false, this.future = false});
  final DateTime day;
  final bool diet;
  final bool workout;
  final bool future;
  bool get any => diet || workout;
  bool get both => diet && workout;
}

class _PathNode extends StatelessWidget {
  const _PathNode({
    required this.index,
    required this.state,
    required this.isToday,
    required this.isLast,
    required this.x,
    required this.nextX,
    required this.segmentDone,
    required this.bounce,
  });

  final int index;
  final _DayState state;
  final bool isToday;
  final bool isLast;
  final double x;
  final double nextX;
  final bool segmentDone;
  final Animation<double> bounce;

  static const _size = 70.0;
  static const _cy = 50.0; // düğüm merkezinin öğe içindeki y konumu

  bool get _milestone => (index + 1) % 7 == 0;

  @override
  Widget build(BuildContext context) {
    final s = state;
    const grey = (AppColors.idle, AppColors.idleShadow);
    final (left, right) = s.future
        ? (grey, grey)
        : s.both
            ? (
                (AppColors.gold, AppColors.goldDark),
                (AppColors.gold, AppColors.goldDark)
              )
            : (
                s.diet ? (AppColors.green, AppColors.greenDark) : grey,
                s.workout ? (AppColors.blue, AppColors.blueDark) : grey,
              );

    final Widget content;
    if (_milestone) {
      content = Text(s.future ? '🎁' : '🏆',
          style: const TextStyle(fontSize: 30));
    } else if (s.future) {
      content = const Icon(Icons.lock_rounded,
          color: AppColors.textMuted, size: 28);
    } else if (s.both) {
      content =
          const Icon(Icons.star_rounded, color: Colors.white, size: 40);
    } else {
      content = Text('${index + 1}',
          style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: s.any ? Colors.white : AppColors.textMuted));
    }

    final l = AppLocalizations.of(context);
    final date = DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag())
        .format(s.day);
    final labelOnRight = x < MediaQuery.sizeOf(context).width / 2;
    final label = Column(
      crossAxisAlignment:
          labelOnRight ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l.dayN(index + 1),
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: s.future ? AppColors.textMuted : AppColors.text)),
        Text(date,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted)),
      ],
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Bir sonraki (yukarıdaki) düğüme giden yol parçası.
        if (!isLast)
          Positioned.fill(
            child: CustomPaint(
              painter: _SegmentPainter(
                from: Offset(x, _cy),
                to: Offset(nextX, _cy - PathMap.itemHeight),
                color: segmentDone ? AppColors.gold : AppColors.idle,
              ),
            ),
          ),
        if (isToday)
          Positioned(
            left: x - _size / 2 - 9,
            top: _cy - _size / 2 - 9,
            child: Container(
              width: _size + 18,
              height: _size + 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.idle, width: 5),
              ),
            ),
          ),
        Positioned(
          left: x - _size / 2,
          top: _cy - _size / 2,
          width: _size,
          height: _size + 6,
          child: Semantics(
            label: l.dayN(index + 1),
            child: GestureDetector(
              onTap: () => _showDay(context, l, date),
              child: CustomPaint(
                painter: _NodePainter(left: left, right: right),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Center(child: content),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: _cy - 20,
          left: labelOnRight ? x + _size / 2 + 16 : null,
          right: labelOnRight
              ? null
              : MediaQuery.sizeOf(context).width - x + _size / 2 + 16,
          child: label,
        ),
        if (isToday)
          AnimatedBuilder(
            animation: bounce,
            builder: (context, child) => Positioned(
              left: x - 40,
              width: 80,
              top: _cy - _size / 2 - 46 - bounce.value * 6,
              child: child!,
            ),
            child: _Bubble(text: l.today),
          ),
      ],
    );
  }

  void _showDay(BuildContext context, AppLocalizations l, String date) {
    final s = state;
    final msg = s.future
        ? '🔒 ${l.dayLocked(index + 1, date)}'
        : '${l.daySummary(index + 1, date)}:  🥗 ${s.diet ? '✓' : '✗'}   '
            '💪 ${s.workout ? '✓' : '✗'}';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        content: Text(msg),
      ));
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border, width: 2),
        ),
        child: Text(text,
            style: const TextStyle(
                color: AppColors.orange,
                fontWeight: FontWeight.w900,
                fontSize: 13,
                letterSpacing: 0.8)),
      ),
    );
  }
}

typedef _Shade = (Color, Color);

/// Alt gölgeli 3B daire; sol yarı diyet, sağ yarı antrenman rengi.
class _NodePainter extends CustomPainter {
  _NodePainter({required this.left, required this.right});
  final _Shade left;
  final _Shade right;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    final top = Rect.fromLTWH(0, 0, d, d);
    final bottom = top.shift(Offset(0, size.height - d));
    void half(Rect r, Color c, double startAngle) => canvas.drawArc(
        r, startAngle, math.pi, true, Paint()..color = c);
    // gölge
    half(bottom, left.$2, math.pi / 2);
    half(bottom, right.$2, -math.pi / 2);
    // yüz
    half(top, left.$1, math.pi / 2);
    half(top, right.$1, -math.pi / 2);
  }

  @override
  bool shouldRepaint(_NodePainter old) =>
      old.left != left || old.right != right;
}

class _SegmentPainter extends CustomPainter {
  _SegmentPainter({required this.from, required this.to, required this.color});
  final Offset from;
  final Offset to;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = (from.dy + to.dy) / 2;
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(from.dx, midY, to.dx, midY, to.dx, to.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SegmentPainter old) =>
      old.from != from || old.to != to || old.color != color;
}
