import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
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
      duration: Duration(milliseconds: _pressed ? 110 : 220),
      curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

/// Smoothly animates integer metric values with tabular digits.
class AnimatedNumber extends StatelessWidget {
  final int value;
  final TextStyle style;
  final String suffix;
  final Duration duration;

  const AnimatedNumber(
    this.value, {
    required this.style,
    this.suffix = '',
    this.duration = const Duration(milliseconds: 520),
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text('$value$suffix', style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (context, val, _) => Text('${val.round()}$suffix', style: style),
    );
  }
}

/// One-shot subtle luxury sheen sweep on entrance (finite so tests settle cleanly).
extension LuxuryMotionWidget on Widget {
  Widget luxurySheen({Duration delay = const Duration(milliseconds: 160)}) =>
      Builder(
        builder: (context) {
          if (MediaQuery.disableAnimationsOf(context)) return this;
          return animate(delay: delay).shimmer(
            duration: 850.ms,
            color: Colors.white.withValues(alpha: 0.42),
            angle: 0.35,
          );
        },
      );
}

class SpeedDialAction {
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const SpeedDialAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.subtitle,
  });
}

/// Luxury morphing Speed-Dial FAB with frosted backdrop and staggered spring menu pills.
class LuxurySpeedDialFab extends StatefulWidget {
  final List<SpeedDialAction> actions;
  final ValueListenable<bool>? hiddenListenable;
  final double bottomOffset;
  final double rightOffset;

  const LuxurySpeedDialFab({
    required this.actions,
    this.hiddenListenable,
    this.bottomOffset = 86,
    this.rightOffset = 16,
    super.key,
  });

  @override
  State<LuxurySpeedDialFab> createState() => _LuxurySpeedDialFabState();
}

class _LuxurySpeedDialFabState extends State<LuxurySpeedDialFab>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    reverseDuration: const Duration(milliseconds: 200),
  );

  void _toggle() {
    if (_open) {
      Haptics.tick();
      _ctrl.reverse();
    } else {
      Haptics.impact();
      _ctrl.forward();
    }
    setState(() => _open = !_open);
  }

  void _close() {
    if (!_open) return;
    Haptics.tick();
    _ctrl.reverse();
    setState(() => _open = false);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final hidden = widget.hiddenListenable;

    Widget buildFabStack(bool isHidden) {
      if (isHidden && _open) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _close();
        });
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          // Frosted scrim overlay when open
          IgnorePointer(
            ignoring: !_open,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final v = Curves.easeOutCubic.transform(_ctrl.value);
                if (v <= 0.001) return const SizedBox.shrink();
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _close,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 6 * v, sigmaY: 6 * v),
                    child: Container(
                      color: p.bg.withValues(alpha: 0.56 * v),
                    ),
                  ),
                );
              },
            ),
          ),
          // Action items + morphing main trigger
          Positioned(
            right: widget.rightOffset,
            bottom: widget.bottomOffset,
            child: AnimatedScale(
              scale: isHidden ? 0 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, action) in widget.actions.indexed)
                    AnimatedBuilder(
                      animation: _ctrl,
                      builder: (context, child) {
                        final reverseIdx = widget.actions.length - 1 - i;
                        final start = (reverseIdx * 0.12).clamp(0.0, 0.45);
                        final t = Interval(
                          start,
                          1.0,
                          curve: Curves.easeOutBack,
                        ).transform(_ctrl.value);
                        if (_ctrl.value <= 0.01) {
                          return const SizedBox.shrink();
                        }
                        return IgnorePointer(
                          ignoring: !_open,
                          child: Opacity(
                            opacity: _ctrl.value.clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, (1 - t) * 20),
                              child: Transform.scale(
                                scale: 0.85 + 0.15 * t,
                                alignment: Alignment.bottomRight,
                                child: child,
                              ),
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PressScale(
                          scale: 0.94,
                          haptic: true,
                          child: Glass(
                            InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                _close();
                                action.onTap();
                              },
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  10,
                                  12,
                                  10,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          action.label,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        if (action.subtitle != null)
                                          Text(
                                            action.subtitle!,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: action.color.withValues(
                                          alpha: 0.28,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: action.color.withValues(
                                            alpha: 0.55,
                                          ),
                                          width: 0.9,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        action.icon,
                                        size: 19,
                                        color: legibleInkOf(action.color),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            radius: 18,
                            blur: true,
                            borderColor: action.color.withValues(alpha: 0.45),
                            glowColor: action.color,
                          ),
                        ),
                      ),
                    ),
                  // Main FAB button
                  PressScale(
                    scale: 0.91,
                    child: Tooltip(
                      message: _open ? '收起菜单' : '新建',
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _open
                                ? [p.elevated, p.track]
                                : [
                                    p.primaryBg,
                                    Color.lerp(
                                      p.primaryBg,
                                      p.dopamineLavenderInk,
                                      0.32,
                                    )!,
                                  ],
                          ),
                          border: Border.all(
                            color: _open
                                ? p.border
                                : Colors.white.withValues(alpha: 0.22),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (_open ? p.shadow : p.dopamineLavender)
                                  .withValues(alpha: _open ? 0.18 : 0.42),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                              spreadRadius: -2,
                            ),
                            BoxShadow(
                              color: p.shadow.withValues(alpha: 0.16),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _toggle,
                            child: Center(
                              child: AnimatedRotation(
                                turns: _open ? 0.125 : 0,
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  Icons.add_rounded,
                                  color: _open ? p.textPrimary : p.primaryFg,
                                  size: 28,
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
          ),
        ],
      );
    }

    if (hidden == null) return buildFabStack(false);
    return ValueListenableBuilder<bool>(
      valueListenable: hidden,
      builder: (context, isHidden, _) => buildFabStack(isHidden),
    );
  }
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
/// Respects system reduced-motion preferences by going straight to the result.
extension MotionWidget on Widget {
  Widget enter({int index = 0, double slideY = 0.04}) {
    final delay = (index.clamp(0, 6) * 28).ms;
    return Builder(
      builder: (context) {
        if (MediaQuery.disableAnimationsOf(context)) return this;
        return animate(delay: delay)
            .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
            .slideY(
              begin: slideY,
              end: 0,
              duration: 220.ms,
              curve: Curves.easeOutCubic,
            );
      },
    );
  }

  Widget enterHorizontal({int index = 0, double slideX = -0.04}) {
    final delay = (index.clamp(0, 6) * 32).ms;
    return Builder(
      builder: (context) {
        if (MediaQuery.disableAnimationsOf(context)) return this;
        return animate(delay: delay)
            .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
            .slideX(
              begin: slideX,
              end: 0,
              duration: 240.ms,
              curve: Curves.easeOutCubic,
            );
      },
    );
  }

  Widget popIn({int index = 0}) {
    final delay = (index.clamp(0, 5) * 32).ms;
    return Builder(
      builder: (context) {
        if (MediaQuery.disableAnimationsOf(context)) return this;
        return animate(delay: delay)
            .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
            .scale(
              begin: const Offset(0.95, 0.95),
              end: const Offset(1, 1),
              duration: 240.ms,
              curve: Curves.easeOutCubic,
            );
      },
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
    final p = paletteOf(context);
    final count = widget.items.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: p.shadow.withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 6),
                spreadRadius: -4,
              ),
              BoxShadow(
                color: p.shadow.withValues(alpha: 0.08),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: RepaintBoundary(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: p.navTop,
                    border: Border.all(color: p.navBorder, width: 1.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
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
                            Haptics.tick();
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
                            } else {
                              Haptics.tick();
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
                                    final fast = Curves.easeOutCubic.transform(
                                      t,
                                    );
                                    final slow = Curves.easeInOutCubic
                                        .transform(t);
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
                                  final tabTints = [
                                    p.dopamineBlue,
                                    p.dopamineLavender,
                                    p.dopamineSage,
                                    p.dopamineRose,
                                  ];
                                  final activeTint =
                                      tabTints[widget.index % tabTints.length];

                                  return Positioned(
                                    left: leftPx,
                                    top: vInset,
                                    width: widthPx,
                                    height: innerHeight - vInset * 2,
                                    child: AnimatedScale(
                                      scale: _pressing ? 1.04 : 1.0,
                                      duration: const Duration(
                                        milliseconds: 140,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 260,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              activeTint.withValues(
                                                alpha: 0.30,
                                              ),
                                              activeTint.withValues(
                                                alpha: 0.16,
                                              ),
                                            ],
                                          ),
                                          border: Border.all(
                                            color: activeTint.withValues(
                                              alpha: 0.45,
                                            ),
                                            width: 0.9,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: activeTint.withValues(
                                                alpha: 0.22,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 3),
                                              spreadRadius: -2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            // Four primary app destinations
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
                                                        size: 20,
                                                        color: widget.index == i
                                                            ? p.navActiveFg
                                                            : p.navInactiveFg,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  AnimatedDefaultTextStyle(
                                                    duration: const Duration(
                                                      milliseconds: 200,
                                                    ),
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      letterSpacing: 0.2,
                                                      fontWeight:
                                                          widget.index == i
                                                          ? FontWeight.w600
                                                          : FontWeight.w500,
                                                      color: widget.index == i
                                                          ? p.navActiveFg
                                                          : p.navInactiveFg,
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
      ),
    );
  }
}
