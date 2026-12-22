import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Exact spring tokens from Mornye's app_motion.dart
abstract final class MornyeMotion {
  static SpringDescription _spring(int ms, [double bounce = 0]) =>
      SpringDescription.withDurationAndBounce(
        duration: Duration(milliseconds: ms),
        bounce: bounce,
      );

  static final SpringDescription fastSpring = _spring(250);
  static final SpringDescription standardSpring = _spring(350);
  static final SpringDescription slowSpring = _spring(500);
  static final SpringDescription snappySpring = _spring(350, 0.15);
  static final SpringDescription carrySpring = _spring(480, 0.15);
  static final SpringDescription landingSpring = _spring(500, 0.22);
  static final SpringDescription glassPressSpring = _spring(300, 0.25);
  static final SpringDescription glassMorphSpring = _spring(480, 0.22);
}

/// Runs Mornye's 9-tap blurred glass shader from assets/shaders/liquid_glass.frag
class MornyeMotionGlass extends StatefulWidget {
  const MornyeMotionGlass({
    super.key,
    required this.sigma,
    required this.tint,
    required this.saturation,
    required this.bodyShade,
    required this.fallback,
  });

  static final _program = ValueNotifier<ui.FragmentProgram?>(null);
  static Future<void>? _preparation;

  static Future<void> prepare() => _preparation ??= _load();

  static Future<void> _load() async {
    try {
      _program.value = await ui.FragmentProgram.fromAsset(
        'assets/shaders/liquid_glass.frag',
      );
    } catch (_) {
      // Falls back cleanly if shader isn't supported
    }
  }

  final double sigma;
  final Color tint;
  final double saturation;
  final double bodyShade;
  final Widget fallback;

  @override
  State<MornyeMotionGlass> createState() => _MornyeMotionGlassState();
}

class _MornyeMotionGlassState extends State<MornyeMotionGlass> {
  (double, Color, double, double)? _parameters;
  ui.ImageFilter? _filter;

  @override
  void initState() {
    super.initState();
    MornyeMotionGlass.prepare();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: MornyeMotionGlass._program,
      builder: (context, program, _) {
        if (program == null || !ui.ImageFilter.isShaderFilterSupported) {
          return widget.fallback;
        }
        final radius =
            widget.sigma * MediaQuery.devicePixelRatioOf(context) * 1.5;
        final tint = widget.tint;
        final params = (radius, tint, widget.saturation, widget.bodyShade);
        if (params != _parameters) {
          _parameters = params;
          final shader = program.fragmentShader()
            ..setFloat(2, radius)
            ..setFloat(3, tint.r)
            ..setFloat(4, tint.g)
            ..setFloat(5, tint.b)
            ..setFloat(6, tint.a)
            ..setFloat(7, widget.saturation)
            ..setFloat(8, widget.bodyShade);
          _filter = ui.ImageFilter.shader(
            shader,
            filterQuality: FilterQuality.low,
          );
        }
        return BackdropFilter(
          filter: _filter!,
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

/// Exact liquid press + drag lean + pointer light from Mornye's mornye_glass_press.dart
class MornyeGlassPress extends StatefulWidget {
  const MornyeGlassPress({
    super.key,
    required this.radius,
    required this.child,
    this.enabled = true,
  });

  final double radius;
  final Widget child;
  final bool enabled;

  @override
  State<MornyeGlassPress> createState() => _MornyeGlassPressState();
}

class _MornyeGlassPressState extends State<MornyeGlassPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
  );
  final _drag = ValueNotifier<Offset>(Offset.zero);
  late final Listenable _motion = Listenable.merge([_press, _drag]);

  Offset? _pointer;
  Offset _origin = Offset.zero;
  Size _size = Size.zero;
  int? _activePointer;
  bool _hovered = false;

  @override
  void dispose() {
    _press.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _measure() {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) _size = box.size;
  }

  void _settle() {
    final target = _activePointer != null ? 1.0 : (_hovered ? 0.3 : 0.0);
    if (MediaQuery.disableAnimationsOf(context)) {
      _press.value = target;
      return;
    }
    _press.animateWith(
      SpringSimulation(
        MornyeMotion.glassPressSpring,
        _press.value,
        target,
        _press.velocity,
        snapToEnd: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final still = MediaQuery.disableAnimationsOf(context);
    return MouseRegion(
      opaque: false,
      onEnter: (e) {
        _measure();
        _hovered = true;
        _pointer = e.localPosition;
        _settle();
      },
      onHover: (e) => _pointer = e.localPosition,
      onExit: (_) {
        _hovered = false;
        _settle();
      },
      child: Listener(
        onPointerDown: (e) {
          if (_activePointer != null) return;
          _measure();
          _activePointer = e.pointer;
          _origin = e.localPosition;
          _pointer = e.localPosition;
          _drag.value = Offset.zero;
          _settle();
        },
        onPointerMove: (e) {
          if (e.pointer != _activePointer) return;
          _pointer = e.localPosition;
          _drag.value = e.localPosition - _origin;
        },
        onPointerUp: (e) {
          if (e.pointer != _activePointer) return;
          _activePointer = null;
          _settle();
        },
        onPointerCancel: (e) {
          if (e.pointer != _activePointer) return;
          _activePointer = null;
          _settle();
        },
        child: AnimatedBuilder(
          animation: _motion,
          child: CustomPaint(
            foregroundPainter: _GlassLightPainter(
              repaint: _motion,
              readCenter: () => _pointer,
              readStrength: () => _press.value.clamp(0.0, 1.0),
              radius: widget.radius,
            ),
            child: RepaintBoundary(child: widget.child),
          ),
          builder: (context, child) {
            final press = _press.value;
            return Transform(
              alignment: Alignment.center,
              transform: still || _size.isEmpty || press == 0
                  ? Matrix4.identity()
                  : _deformation(press),
              transformHitTests: false,
              child: child,
            );
          },
        ),
      ),
    );
  }

  Matrix4 _deformation(double press) {
    final swell = (_size.shortestSide * 0.10).clamp(2.0, 5.0) * press;
    var scaleX = 1 + swell / _size.width;
    var scaleY = 1 + swell / _size.height;
    final lean = Offset(
      (_drag.value.dx / 40).clamp(-1.0, 1.0),
      (_drag.value.dy / 40).clamp(-1.0, 1.0),
    );
    final bias = math.max(press, 0.0);
    scaleX += (lean.dx.abs() * 0.05 - lean.dy.abs() * 0.025) * bias;
    scaleY += (lean.dy.abs() * 0.05 - lean.dx.abs() * 0.025) * bias;
    return Matrix4.identity()
      ..translateByDouble(lean.dx * 3 * bias, lean.dy * 3 * bias, 0, 1)
      ..scaleByDouble(scaleX, scaleY, 1, 1);
  }
}

class _GlassLightPainter extends CustomPainter {
  const _GlassLightPainter({
    required Listenable repaint,
    required this.readCenter,
    required this.readStrength,
    required this.radius,
  }) : super(repaint: repaint);

  final Offset? Function() readCenter;
  final double Function() readStrength;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final strength = readStrength();
    if (strength <= 0) return;
    final bounds = Offset.zero & size;
    final focus = readCenter() ?? bounds.center;
    final reach = size.longestSide.clamp(40.0, 180.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, Radius.circular(radius)),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.20 * strength),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: focus, radius: reach)),
    );
  }

  @override
  bool shouldRepaint(covariant _GlassLightPainter oldDelegate) =>
      radius != oldDelegate.radius;
}

/// Drop-in wrapper used by CustomFontButton
class LiquidGlassButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double borderRadius;

  const LiquidGlassButton({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = 18.0,
  });

  @override
  Widget build(BuildContext context) {
    return MornyeGlassPress(
      radius: borderRadius,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Stack(
            children: [
              Positioned.fill(
                child: MornyeMotionGlass(
                  sigma: 12,
                  tint: Colors.white.withValues(alpha: 0.14),
                  saturation: 1.25,
                  bodyShade: 0.12,
                  fallback: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                    width: 1.0,
                  ),
                ),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
