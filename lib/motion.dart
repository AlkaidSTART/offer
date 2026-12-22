import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

/// Tactile press-down scale feedback that does not interfere with child
/// GestureDetectors, InkWells, or LongPressDraggables.
class PressScale extends StatefulWidget {
  final Widget child;
  final double scale;
  final bool haptic;

  const PressScale({
    required this.child,
    this.scale = 0.97,
    this.haptic = false,
    super.key,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    if (value && widget.haptic) {
      HapticFeedback.selectionClick();
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _setPressed(true),
    onPointerUp: (_) => _setPressed(false),
    onPointerCancel: (_) => _setPressed(false),
    child: AnimatedScale(
      scale: _pressed ? widget.scale : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: widget.child,
    ),
  );
}

/// Smoothly expands or collapses [child] with combined size and opacity
/// transitions.
class Collapsible extends StatelessWidget {
  final bool open;
  final Widget child;
  final Duration duration;

  const Collapsible({
    required this.open,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
    super.key,
  });

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        opacity: open ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        child: open ? child : const SizedBox(width: double.infinity, height: 0),
      ),
    ),
  );
}

/// Material Motion shared-axis page route for smooth navigation transitions.
Route<T> sharedAxisRoute<T>(
  Widget page, {
  SharedAxisTransitionType type = SharedAxisTransitionType.horizontal,
}) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 320),
  reverseTransitionDuration: const Duration(milliseconds: 260),
  pageBuilder: (context, animation, secondaryAnimation) => page,
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: type,
        fillColor: Colors.transparent,
        child: child,
      ),
);

/// Declarative staggered entrance helpers powered by `flutter_animate`.
extension MotionWidget on Widget {
  Widget enter({int index = 0, double slideY = 0.05}) {
    final delay = (index.clamp(0, 8) * 35).ms;
    return animate(delay: delay)
        .fadeIn(duration: 260.ms, curve: Curves.easeOutCubic)
        .slideY(
          begin: slideY,
          end: 0,
          duration: 280.ms,
          curve: Curves.easeOutCubic,
        );
  }

  Widget enterHorizontal({int index = 0, double slideX = -0.05}) {
    final delay = (index.clamp(0, 8) * 45).ms;
    return animate(delay: delay)
        .fadeIn(duration: 260.ms, curve: Curves.easeOutCubic)
        .slideX(
          begin: slideX,
          end: 0,
          duration: 300.ms,
          curve: Curves.easeOutCubic,
        );
  }

  Widget popIn({int index = 0}) {
    final delay = (index.clamp(0, 6) * 45).ms;
    return animate(delay: delay)
        .fadeIn(duration: 260.ms, curve: Curves.easeOutCubic)
        .scale(
          begin: const Offset(0.92, 0.92),
          end: const Offset(1, 1),
          duration: 320.ms,
          curve: Curves.easeOutBack,
        );
  }
}
