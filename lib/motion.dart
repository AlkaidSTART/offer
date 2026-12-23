import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics.dart';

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
      Haptics.tap();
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

class LiquidTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const LiquidTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

/// Floating Liquid Glass Capsule bottom navigation bar with fluid droplet
/// stretch transitions and horizontal scrub support.
class LiquidTabBar extends StatefulWidget {
  final int index;
  final List<LiquidTabItem> items;
  final ValueChanged<int> onChanged;
  final Color accent;
  final Color ink;
  final Color activeTint;

  const LiquidTabBar({
    required this.index,
    required this.items,
    required this.onChanged,
    required this.accent,
    required this.ink,
    required this.activeTint,
    super.key,
  });

  @override
  State<LiquidTabBar> createState() => _LiquidTabBarState();
}

class _LiquidTabBarState extends State<LiquidTabBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late double _from = widget.index.toDouble();
  late double _to = widget.index.toDouble();
  double? _dragPos;
  bool _pressing = false;

  @override
  void didUpdateWidget(covariant LiquidTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && _dragPos == null) {
      _animateTo(widget.index.toDouble());
    }
  }

  void _animateTo(double target) {
    _from = _currentCenter();
    _to = target;
    _controller.forward(from: 0);
  }

  double _currentCenter() {
    if (_dragPos != null) return _dragPos!;
    final t = Curves.easeOutCubic.transform(_controller.value);
    return lerpDouble(_from, _to, t) ?? _to;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = widget.items.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 332),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                blurRadius: 28,
                offset: const Offset(0, 12),
                spreadRadius: -4,
              ),
              BoxShadow(
                color: widget.accent.withValues(alpha: isDark ? 0.12 : 0.24),
                blurRadius: 18,
                offset: const Offset(0, 6),
                spreadRadius: -6,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark
                        ? [const Color(0xd8283431), const Color(0xe61c2523)]
                        : [
                            Colors.white.withValues(alpha: 0.78),
                            Colors.white.withValues(alpha: 0.56),
                          ],
                  ),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.white.withValues(alpha: 0.94),
                    width: 1.3,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final slotWidth = constraints.maxWidth / count;
                      final innerHeight = constraints.maxHeight;

                      void updateDrag(double localX) {
                        final pos = ((localX / slotWidth) - 0.5).clamp(
                          0.0,
                          (count - 1).toDouble(),
                        );
                        final nearest = pos.round();
                        if (nearest != widget.index) {
                          widget.onChanged(nearest);
                        }
                        setState(() => _dragPos = pos);
                      }

                      return GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: (d) {
                          setState(() {
                            _pressing = true;
                            _dragPos = widget.index.toDouble();
                          });
                        },
                        onHorizontalDragUpdate: (d) =>
                            updateDrag(d.localPosition.dx),
                        onHorizontalDragEnd: (_) {
                          final current = _dragPos ?? widget.index.toDouble();
                          final target = current.round();
                          setState(() {
                            _pressing = false;
                            _dragPos = null;
                            _from = current;
                            _to = target.toDouble();
                          });
                          _controller.forward(from: 0);
                          if (target != widget.index) {
                            widget.onChanged(target);
                          }
                        },
                        onHorizontalDragCancel: () {
                          final current = _dragPos ?? widget.index.toDouble();
                          setState(() {
                            _pressing = false;
                            _dragPos = null;
                            _from = current;
                            _to = widget.index.toDouble();
                          });
                          _controller.forward(from: 0);
                        },
                        child: Stack(
                          children: [
                            // Liquid sliding capsule indicator
                            AnimatedBuilder(
                              animation: _controller,
                              builder: (context, _) {
                                final double leftSlot;
                                final double rightSlot;
                                if (_dragPos != null) {
                                  leftSlot = _dragPos!;
                                  rightSlot = _dragPos! + 1;
                                } else {
                                  final t = _controller.value;
                                  final fast = Curves.easeOutCubic.transform(t);
                                  final slow = Curves.easeInOutCubic.transform(
                                    t,
                                  );
                                  if (_to >= _from) {
                                    leftSlot = lerpDouble(_from, _to, slow)!;
                                    rightSlot = lerpDouble(
                                      _from + 1,
                                      _to + 1,
                                      fast,
                                    )!;
                                  } else {
                                    leftSlot = lerpDouble(_from, _to, fast)!;
                                    rightSlot = lerpDouble(
                                      _from + 1,
                                      _to + 1,
                                      slow,
                                    )!;
                                  }
                                }
                                final stretch = (rightSlot - leftSlot - 1.0)
                                    .clamp(0.0, 1.0);
                                final leftPx = leftSlot * slotWidth;
                                final widthPx =
                                    (rightSlot - leftSlot) * slotWidth;
                                final vInset = stretch * 3.5;

                                return Positioned(
                                  left: leftPx,
                                  top: vInset,
                                  width: widthPx,
                                  height: innerHeight - vInset * 2,
                                  child: AnimatedScale(
                                    scale: _pressing ? 1.04 : 1.0,
                                    duration: const Duration(milliseconds: 140),
                                    curve: Curves.easeOutCubic,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: isDark
                                              ? [
                                                  widget.accent.withValues(
                                                    alpha: 0.30,
                                                  ),
                                                  widget.activeTint.withValues(
                                                    alpha: 0.42,
                                                  ),
                                                ]
                                              : [
                                                  widget.accent.withValues(
                                                    alpha: 0.96,
                                                  ),
                                                  const Color(0xffaeead9)
                                                      .withValues(alpha: 0.86),
                                                ],
                                        ),
                                        border: Border.all(
                                          color: isDark
                                              ? widget.accent.withValues(
                                                  alpha: 0.36,
                                                )
                                              : Colors.white.withValues(
                                                  alpha: 0.88,
                                                ),
                                          width: 1.1,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: widget.accent.withValues(
                                              alpha: isDark ? 0.22 : 0.48,
                                            ),
                                            blurRadius: 14,
                                            offset: const Offset(0, 4),
                                            spreadRadius: -3,
                                          ),
                                        ],
                                      ),
                                      child: Stack(
                                        children: [
                                          // Top glossy specular highlight
                                          Positioned(
                                            top: 2,
                                            left: 14,
                                            right: 14,
                                            height: 16,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Colors.white.withValues(
                                                      alpha: isDark
                                                          ? 0.20
                                                          : 0.62,
                                                    ),
                                                    Colors.white.withValues(
                                                      alpha: 0.0,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            // Three route tabs
                            Row(
                              children: [
                                for (final (i, item) in widget.items.indexed)
                                  Expanded(
                                    child: PressScale(
                                      scale: 0.92,
                                      child: Material(
                                        type: MaterialType.transparency,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          splashColor: Colors.transparent,
                                          highlightColor: Colors.transparent,
                                          onTap: () => widget.onChanged(i),
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                AnimatedScale(
                                                  scale: widget.index == i
                                                      ? 1.08
                                                      : 0.98,
                                                  duration: const Duration(
                                                    milliseconds: 220,
                                                  ),
                                                  curve: Curves.easeOutBack,
                                                  child: AnimatedSwitcher(
                                                    duration: const Duration(
                                                      milliseconds: 180,
                                                    ),
                                                    child: Icon(
                                                      widget.index == i
                                                          ? item.activeIcon
                                                          : item.icon,
                                                      key: ValueKey(
                                                        widget.index == i,
                                                      ),
                                                      size: 22,
                                                      color: widget.index == i
                                                          ? (isDark
                                                                ? widget.accent
                                                                : widget.ink)
                                                          : (isDark
                                                                ? Colors.white60
                                                                : Colors
                                                                      .black54),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                AnimatedDefaultTextStyle(
                                                  duration: const Duration(
                                                    milliseconds: 200,
                                                  ),
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    letterSpacing: 0.2,
                                                    fontWeight:
                                                        widget.index == i
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: widget.index == i
                                                        ? (isDark
                                                              ? widget.accent
                                                              : widget.ink)
                                                        : (isDark
                                                              ? Colors.white60
                                                              : Colors.black54),
                                                  ),
                                                  child: Text(item.label),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
