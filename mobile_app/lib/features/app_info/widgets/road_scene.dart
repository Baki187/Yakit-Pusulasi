import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Giriş ekranındaki yol çizimi: araba soldan girer ve varış iğnesinin yanında
/// durur (docs/modules/app-info.md Bölüm 4). Süs olduğu için ekran okuyucudan
/// gizlidir.
///
/// Klavye açıkken, yatay modda ve kısa ekranda yer tutmaz. Pencere ölçülerini
/// kendisi izler; böylece klavye hareketi formu yeniden çizdirmez.
class RoadScene extends StatefulWidget {
  static const double height = 140;
  static const Duration duration = Duration(seconds: 4);

  /// Uygulama çubuğunun altında, sistem çubukları ve klavye dışında kalan
  /// yükseklik bundan azsa çizim gösterilmez.
  static const double minAvailableHeight = 600;

  const RoadScene({super.key});

  @override
  State<RoadScene> createState() => _RoadSceneState();
}

class _RoadSceneState extends State<RoadScene>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: RoadScene.duration);
  late final Animation<double> _progress =
      CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = _fits();
    _startIfNeeded();
  }

  @override
  void didChangeMetrics() {
    final visible = _fits();
    if (visible == _visible) return;
    setState(() => _visible = visible);
    _startIfNeeded();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  bool _fits() {
    final view = View.of(context);
    final size = view.physicalSize / view.devicePixelRatio;
    if (view.viewInsets.bottom > 0 || size.width > size.height) return false;
    final systemBars =
        (view.padding.top + view.padding.bottom) / view.devicePixelRatio;
    return size.height - systemBars - kToolbarHeight >=
        RoadScene.minAvailableHeight;
  }

  /// Animasyon ilk görünüşte bir kez oynar; çizim gizlenip geri gelince
  /// yinelenmez.
  void _startIfNeeded() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_visible && _controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: RepaintBoundary(
          child: CustomPaint(
            size: const Size(double.infinity, RoadScene.height),
            painter: RoadScenePainter(
              progress: _progress,
              horizon: colors.border,
              road: scheme.surfaceContainerHighest,
              roadLine: colors.mutedText,
              car: scheme.primary,
              carWindow: scheme.surface,
              wheel: scheme.onSurface,
              pin: scheme.secondary,
              pinCenter: scheme.surface,
            ),
          ),
        ),
      ),
    );
  }
}

class RoadScenePainter extends CustomPainter {
  /// 0: araba ekranın solunda, 1: varış iğnesinin yanında.
  final Animation<double> progress;
  final Color horizon;
  final Color road;
  final Color roadLine;
  final Color car;
  final Color carWindow;
  final Color wheel;
  final Color pin;
  final Color pinCenter;

  RoadScenePainter({
    required this.progress,
    required this.horizon,
    required this.road,
    required this.roadLine,
    required this.car,
    required this.carWindow,
    required this.wheel,
    required this.pin,
    required this.pinCenter,
  }) : super(repaint: progress);

  static const double _horizonY = 64;
  static const double _roadTop = 92;
  static const double _roadBottom = 132;
  static const double _carWidth = 68;

  /// Tekerleklerin yola değdiği yükseklik.
  static const double _carGround = 106;

  @override
  void paint(Canvas canvas, Size size) {
    // Araba görünür alanın dışından girer.
    canvas.clipRect(Offset.zero & size);
    final pinX = size.width * 0.84;
    _paintRoad(canvas, size);
    _paintPin(canvas, Offset(pinX, _roadTop));

    const start = -_carWidth;
    final end = pinX - 20 - _carWidth;
    _paintCar(canvas, start + (end - start) * progress.value);
  }

  void _paintRoad(Canvas canvas, Size size) {
    canvas.drawLine(
      const Offset(0, _horizonY),
      Offset(size.width, _horizonY),
      Paint()
        ..color = horizon
        ..strokeWidth = 2,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, _roadTop, size.width, _roadBottom),
      Paint()..color = road,
    );
    final dash = Paint()
      ..color = roadLine
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const y = (_roadTop + _roadBottom) / 2 + 6;
    for (var x = 8.0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, y), Offset(x + 16, y), dash);
    }
  }

  /// Ucu [tip] noktasında duran varış iğnesi.
  void _paintPin(Canvas canvas, Offset tip) {
    const radius = 15.0;
    final center = tip.translate(0, -36);
    final shape = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
          tip.dx - 4, tip.dy - 14, center.dx - radius, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), math.pi,
          math.pi, false)
      ..quadraticBezierTo(tip.dx + 4, tip.dy - 14, tip.dx, tip.dy)
      ..close();
    canvas.drawPath(shape, Paint()..color = pin);
    canvas.drawCircle(center, 5.5, Paint()..color = pinCenter);
  }

  /// Yandan görünen, sağa giden araba; [left] sol kenarıdır.
  void _paintCar(Canvas canvas, double left) {
    canvas.save();
    canvas.translate(left, _carGround);
    final body = Paint()..color = car;
    canvas.drawPath(
      Path()
        ..moveTo(12, -22)
        ..lineTo(21, -38)
        ..lineTo(43, -38)
        ..lineTo(55, -22)
        ..close(),
      body,
    );
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        0,
        -24,
        _carWidth,
        -7,
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(9),
        bottomLeft: const Radius.circular(4),
        bottomRight: const Radius.circular(4),
      ),
      body,
    );
    final window = Paint()..color = carWindow;
    canvas.drawPath(
      Path()
        ..moveTo(18, -24)
        ..lineTo(23.5, -34)
        ..lineTo(31, -34)
        ..lineTo(31, -24)
        ..close(),
      window,
    );
    canvas.drawPath(
      Path()
        ..moveTo(34, -24)
        ..lineTo(34, -34)
        ..lineTo(41, -34)
        ..lineTo(49, -24)
        ..close(),
      window,
    );
    for (final x in const [16.0, 52.0]) {
      canvas.drawCircle(Offset(x, -8), 8, Paint()..color = wheel);
      canvas.drawCircle(Offset(x, -8), 3, window);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RoadScenePainter old) =>
      old.progress != progress ||
      old.horizon != horizon ||
      old.road != road ||
      old.roadLine != roadLine ||
      old.car != car ||
      old.carWindow != carWindow ||
      old.wheel != wheel ||
      old.pin != pin ||
      old.pinCenter != pinCenter;
}
