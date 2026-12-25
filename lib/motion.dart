import 'dart:math' as math;
import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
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
                                        color: p.track,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        action.icon,
                                        size: 19,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            radius: 18,
                            blur: true,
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
                          color: _open ? p.elevated : p.primaryBg,
                          border: Border.all(
                            color: _open
                                ? p.border
                                : Colors.white.withValues(alpha: 0.12),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: p.shadow.withValues(
                                alpha: _open ? 0.14 : 0.22,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                              spreadRadius: -2,
                            ),
                            BoxShadow(
                              color: p.shadow.withValues(alpha: 0.10),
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

/// iOS-style interruptible spring collapsible container (matches SwiftUI
/// `.spring(response: 0.35, dampingFraction: 0.86)` disclosure motion).
///
/// Combines spring-driven height folding, subtle depth scale, vertical tuck,
/// and opacity fade, while preserving card shadows when fully expanded.
class IosCollapsible extends StatefulWidget {
  final bool open;
  final Widget child;

  const IosCollapsible({
    required this.open,
    required this.child,
    super.key,
  });

  @override
  State<IosCollapsible> createState() => _IosCollapsibleState();
}

class _IosCollapsibleState extends State<IosCollapsible>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 28.0,
  );
  static const _tolerance = Tolerance(distance: 1e-3, velocity: 1e-3);

  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: widget.open ? 1.0 : 0.0,
  );

  @override
  void didUpdateWidget(covariant IosCollapsible oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) {
      final target = widget.open ? 1.0 : 0.0;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _controller.value = target;
      } else {
        final simulation = SpringSimulation(
          _spring,
          _controller.value,
          target,
          _controller.velocity,
          tolerance: _tolerance,
        );
        _controller.animateWith(simulation);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final raw = _controller.value;
      final t = raw.clamp(0.0, 1.0);
      final animating = _controller.isAnimating;
      if (!widget.open && !animating && t <= 0.001) {
        return const SizedBox(width: double.infinity, height: 0);
      }
      if (widget.open && !animating && t >= 0.999) {
        return child!;
      }
      final opacity = ((t - 0.12) / 0.88).clamp(0.0, 1.0);
      final scale = lerpDouble(0.955, 1.0, t)!;
      final translateY = lerpDouble(-10.0, 0.0, t)!;
      return IgnorePointer(
        ignoring: !widget.open,
        child: ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: t,
            child: Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, translateY),
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.topCenter,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Sliver counterpart of [IosCollapsible] that preserves lazy sliver layout
/// (e.g. [SliverList.builder]) while matching the exact iOS spring fold,
/// opacity fade, vertical tuck, and subtle depth scale motion.
class SliverIosCollapsible extends StatefulWidget {
  final bool open;
  final Widget sliver;

  const SliverIosCollapsible({
    required this.open,
    required this.sliver,
    super.key,
  });

  @override
  State<SliverIosCollapsible> createState() => _SliverIosCollapsibleState();
}

class _SliverIosCollapsibleState extends State<SliverIosCollapsible>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 28.0,
  );
  static const _tolerance = Tolerance(distance: 1e-3, velocity: 1e-3);

  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: widget.open ? 1.0 : 0.0,
  );

  @override
  void didUpdateWidget(covariant SliverIosCollapsible oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) {
      final target = widget.open ? 1.0 : 0.0;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _controller.value = target;
      } else {
        final simulation = SpringSimulation(
          _spring,
          _controller.value,
          target,
          _controller.velocity,
          tolerance: _tolerance,
        );
        _controller.animateWith(simulation);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final t = _controller.value.clamp(0.0, 1.0);
      final animating = _controller.isAnimating;
      if (!widget.open && !animating && t <= 0.001) {
        return const SliverToBoxAdapter(child: SizedBox.shrink());
      }
      final opacity = ((t - 0.12) / 0.88).clamp(0.0, 1.0);
      final scale = lerpDouble(0.955, 1.0, t)!;
      final translateY = lerpDouble(-10.0, 0.0, t)!;
      return _SliverIosFold(
        factor: t,
        opacity: opacity,
        scale: scale,
        translateY: translateY,
        animating: animating,
        sliver: widget.sliver,
      );
    },
  );
}

class _SliverIosFold extends SingleChildRenderObjectWidget {
  final double factor;
  final double opacity;
  final double scale;
  final double translateY;
  final bool animating;

  const _SliverIosFold({
    required this.factor,
    required this.opacity,
    required this.scale,
    required this.translateY,
    required this.animating,
    required Widget sliver,
  }) : super(child: sliver);

  @override
  _RenderSliverIosFold createRenderObject(BuildContext context) =>
      _RenderSliverIosFold(factor, opacity, scale, translateY, animating);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliverIosFold renderObject,
  ) {
    renderObject
      ..factor = factor
      ..opacity = opacity
      ..scale = scale
      ..translateY = translateY
      ..animating = animating;
  }
}

class _RenderSliverIosFold extends RenderProxySliver {
  _RenderSliverIosFold(
    this._factor,
    this._opacity,
    this._scale,
    this._translateY,
    this._animating,
  );

  double _factor;
  double get factor => _factor;
  set factor(double value) {
    if (_factor == value) return;
    _factor = value;
    markNeedsLayout();
  }

  double _opacity;
  double get opacity => _opacity;
  set opacity(double value) {
    if (_opacity == value) return;
    _opacity = value;
    markNeedsPaint();
  }

  double _scale;
  double get scale => _scale;
  set scale(double value) {
    if (_scale == value) return;
    _scale = value;
    markNeedsPaint();
  }

  double _translateY;
  double get translateY => _translateY;
  set translateY(double value) {
    if (_translateY == value) return;
    _translateY = value;
    markNeedsPaint();
  }

  bool _animating;
  bool get animating => _animating;
  set animating(bool value) {
    if (_animating == value) return;
    _animating = value;
    markNeedsLayout();
  }

  final LayerHandle<ClipRectLayer> _clipLayer = LayerHandle<ClipRectLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();
  final LayerHandle<TransformLayer> _transformLayer =
      LayerHandle<TransformLayer>();

  @override
  bool get alwaysNeedsCompositing =>
      child != null && (_animating || _factor < 0.999);

  @override
  void performLayout() {
    if (child == null || (!_animating && _factor <= 0.001)) {
      geometry = SliverGeometry.zero;
      return;
    }
    child!.layout(constraints, parentUsesSize: true);
    final cg = child!.geometry!;
    if (!_animating && _factor >= 0.999) {
      geometry = cg;
      return;
    }
    final f = _factor.clamp(0.0, 1.0);
    final scrollExtent = cg.scrollExtent * f;
    final maxPaintExtent = cg.maxPaintExtent * f;
    final paintExtent = math.min(
      cg.paintExtent * f,
      math.min(maxPaintExtent, constraints.remainingPaintExtent),
    );
    final layoutExtent = math.min(cg.layoutExtent * f, paintExtent);
    final cacheExtent = math.min(
      cg.cacheExtent * f,
      constraints.remainingCacheExtent,
    );
    geometry = SliverGeometry(
      scrollExtent: scrollExtent,
      paintExtent: paintExtent,
      layoutExtent: layoutExtent,
      maxPaintExtent: maxPaintExtent,
      paintOrigin: cg.paintOrigin,
      hitTestExtent: 0.0,
      visible: paintExtent > 0.0 && _opacity > 0.0,
      hasVisualOverflow: true,
      cacheExtent: cacheExtent,
    );
  }

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) {
    if (_animating || _factor <= 0.001) return false;
    return super.hitTestChildren(
      result,
      mainAxisPosition: mainAxisPosition,
      crossAxisPosition: crossAxisPosition,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || geometry == null || !geometry!.visible) {
      _clipLayer.layer = null;
      _opacityLayer.layer = null;
      _transformLayer.layer = null;
      return;
    }
    if (!_animating && _factor >= 0.999) {
      _clipLayer.layer = null;
      _opacityLayer.layer = null;
      _transformLayer.layer = null;
      context.paintChild(child!, offset);
      return;
    }
    final clipRect = Rect.fromLTWH(
      0,
      0,
      constraints.crossAxisExtent,
      geometry!.paintExtent,
    );
    final alpha = (_opacity * 255).round().clamp(0, 255);
    if (alpha == 0 || clipRect.isEmpty) {
      _clipLayer.layer = null;
      _opacityLayer.layer = null;
      _transformLayer.layer = null;
      return;
    }
    final halfW = constraints.crossAxisExtent / 2;
    final transform = Matrix4.translationValues(halfW, _translateY, 0.0)
      ..multiply(Matrix4.diagonal3Values(_scale, _scale, 1.0))
      ..multiply(Matrix4.translationValues(-halfW, 0.0, 0.0));
    _clipLayer.layer = context.pushClipRect(
      needsCompositing,
      offset,
      clipRect,
      (context, offset) {
        _opacityLayer.layer = context.pushOpacity(
          offset,
          alpha,
          (context, offset) {
            _transformLayer.layer = context.pushTransform(
              needsCompositing,
              offset,
              transform,
              (context, offset) => context.paintChild(child!, offset),
              oldLayer: _transformLayer.layer,
            );
          },
          oldLayer: _opacityLayer.layer,
        );
      },
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  void dispose() {
    _clipLayer.layer = null;
    _opacityLayer.layer = null;
    _transformLayer.layer = null;
    super.dispose();
  }
}

/// iOS-style spring-driven disclosure chevron that rotates smoothly between
/// collapsed (pointing right `>`) and expanded (pointing down `v`).
class IosDisclosureChevron extends StatefulWidget {
  final bool open;
  final Color color;
  final double size;

  const IosDisclosureChevron({
    required this.open,
    required this.color,
    this.size = 18,
    super.key,
  });

  @override
  State<IosDisclosureChevron> createState() => _IosDisclosureChevronState();
}

class _IosDisclosureChevronState extends State<IosDisclosureChevron>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 26.0,
  );
  static const _tolerance = Tolerance(distance: 1e-3, velocity: 1e-3);

  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: widget.open ? 1.0 : 0.0,
  );

  @override
  void didUpdateWidget(covariant IosDisclosureChevron oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) {
      final target = widget.open ? 1.0 : 0.0;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _controller.value = target;
      } else {
        _controller.animateWith(
          SpringSimulation(
            _spring,
            _controller.value,
            target,
            _controller.velocity,
            tolerance: _tolerance,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: Icon(
      Icons.chevron_right_rounded,
      color: widget.color,
      size: widget.size,
    ),
    builder: (context, child) => Transform.rotate(
      angle: _controller.value * (math.pi / 2),
      child: child,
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
  final bool badge;

  const LiquidTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badge = false,
  });
}

/// Floating Liquid Glass Capsule bottom navigation bar with fluid droplet
/// stretch transitions, horizontal scrub support, and optional 1:1 [PageController] sync.
class LiquidTabBar extends StatefulWidget {
  final int index;
  final List<LiquidTabItem> items;
  final ValueChanged<int> onChanged;
  final PageController? pageController;
  final VoidCallback? onScrubStart;
  final ValueChanged<double>? onScrub;
  final ValueChanged<int>? onScrubEnd;
  final Color accent;
  final Color ink;
  final Color activeTint;

  const LiquidTabBar({
    required this.index,
    required this.items,
    required this.onChanged,
    this.pageController,
    this.onScrubStart,
    this.onScrub,
    this.onScrubEnd,
    required this.accent,
    required this.ink,
    required this.activeTint,
    super.key,
  });

  @override
  State<LiquidTabBar> createState() => _LiquidTabBarState();
}

class _LiquidTabBarState extends State<LiquidTabBar>
    with TickerProviderStateMixin {
  // Crisp, silky iOS spring: responsive snap with a subtle organic settle.
  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 355.0,
    damping: 24.5,
  );
  static const _springTolerance = Tolerance(distance: 1e-3, velocity: 1e-3);

  late final AnimationController _posController = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );
  late final AnimationController _pressController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
    reverseDuration: const Duration(milliseconds: 240),
  );

  bool _dragging = false;
  double _dragVelocity = 0.0;
  int? _pressedIndex;
  int _lastScrubSlot = 0;
  double? _lastPageValue;
  int? _lastPageTimeUs;
  double _pageVelocity = 0.0;

  @override
  void initState() {
    super.initState();
    _lastScrubSlot = widget.index;
    widget.pageController?.addListener(_onPageScroll);
  }

  @override
  void didUpdateWidget(covariant LiquidTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageController != widget.pageController) {
      oldWidget.pageController?.removeListener(_onPageScroll);
      widget.pageController?.addListener(_onPageScroll);
    }
    if (oldWidget.index != widget.index && !_dragging) {
      // If a PageController is actively scrolling to this index, let _onPageScroll drive it;
      // otherwise spring smoothly.
      final pc = widget.pageController;
      final page = (pc != null && pc.hasClients) ? pc.page : null;
      if (page == null || (page - widget.index).abs() < 0.01) {
        _springTo(widget.index.toDouble());
      }
    }
  }

  void _onPageScroll() {
    if (_dragging) return;
    final pc = widget.pageController;
    if (pc == null || !pc.hasClients) return;
    final page = pc.page;
    if (page == null) return;

    final nowUs = DateTime.now().microsecondsSinceEpoch;
    if (_lastPageValue != null && _lastPageTimeUs != null) {
      final dt = (nowUs - _lastPageTimeUs!) / 1e6;
      if (dt > 0.0005 && dt < 0.1) {
        final instantV = (page - _lastPageValue!) / dt;
        _pageVelocity = lerpDouble(_pageVelocity, instantV, 0.35)!;
      } else if (dt >= 0.1) {
        _pageVelocity = 0.0;
      }
    }
    _lastPageValue = page;
    _lastPageTimeUs = nowUs;

    if ((page - page.roundToDouble()).abs() < 0.001) {
      _pageVelocity = 0.0;
    }
    _posController.value = page;
  }

  void _springTo(double target, {double? velocity}) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _posController.value = target;
      return;
    }
    final current = _posController.value;
    final initialVelocity = velocity ?? _posController.velocity;
    final simulation = SpringSimulation(
      _spring,
      current,
      target,
      initialVelocity,
      tolerance: _springTolerance,
    );
    _posController.animateWith(simulation);
  }

  double _applyRubberBand(double rawPos, double maxPos) {
    if (rawPos < 0) {
      return -0.22 * (1 - math.exp(rawPos * 3.0));
    }
    if (rawPos > maxPos) {
      final over = rawPos - maxPos;
      return maxPos + 0.22 * (1 - math.exp(-over * 3.0));
    }
    return rawPos;
  }

  @override
  void dispose() {
    widget.pageController?.removeListener(_onPageScroll);
    _posController.dispose();
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final count = widget.items.length;
    final maxSlot = (count - 1).toDouble();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 356),
        child: AnimatedBuilder(
          animation: _pressController,
          builder: (context, child) {
            final pressT = Curves.easeOutCubic.transform(
              _pressController.value,
            );
            return Transform.scale(
              scale: lerpDouble(1.0, 1.012, pressT)!,
              child: child,
            );
          },
          child: Container(
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: p.shadow.withValues(alpha: 0.09),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                  spreadRadius: -6,
                ),
                BoxShadow(
                  color: p.shadow.withValues(alpha: 0.045),
                  blurRadius: 6,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: RepaintBoundary(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 12,
                    sigmaY: 12,
                    tileMode: TileMode.clamp,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [p.navTop, p.navBottom],
                      ),
                      border: Border.all(color: p.navBorder, width: 0.75),
                    ),
                    // Subtle inner hairline for clean transparent glass edge
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final slotWidth = constraints.maxWidth / count;
                            final innerHeight = constraints.maxHeight;

                            void updateDrag(double localX, double deltaDx) {
                              final rawPos = (localX / slotWidth) - 0.5;
                              final pos = _applyRubberBand(rawPos, maxSlot);
                              final nearest = pos.round().clamp(0, count - 1);
                              if (nearest != _lastScrubSlot) {
                                _lastScrubSlot = nearest;
                                Haptics.tick();
                                // Only switch eagerly if not using continuous PageView scrub
                                if (widget.onScrub == null &&
                                    nearest != widget.index) {
                                  widget.onChanged(nearest);
                                }
                              }
                              // Smooth instantaneous velocity in slots/sec
                              final instantV = (deltaDx / slotWidth) * 60.0;
                              _dragVelocity = lerpDouble(
                                _dragVelocity,
                                instantV,
                                0.35,
                              )!;
                              _posController.value = pos;
                              widget.onScrub?.call(pos);
                            }

                            return GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onHorizontalDragStart: (d) {
                                Haptics.tick();
                                _dragging = true;
                                _pressedIndex = null;
                                _dragVelocity = 0.0;
                                _pageVelocity = 0.0;
                                _lastScrubSlot = _posController.value
                                    .round()
                                    .clamp(0, count - 1);
                                _posController.stop();
                                _pressController.forward();
                                widget.onScrubStart?.call();
                              },
                              onHorizontalDragUpdate: (d) =>
                                  updateDrag(d.localPosition.dx, d.delta.dx),
                              onHorizontalDragEnd: (d) {
                                _dragging = false;
                                _pressController.reverse();
                                final velocitySlots =
                                    ((d.primaryVelocity ?? 0.0) / slotWidth)
                                        .clamp(-14.0, 14.0);
                                final projected =
                                    _posController.value +
                                    velocitySlots * 0.055;
                                final target = projected.round().clamp(
                                  0,
                                  count - 1,
                                );
                                _dragVelocity = 0.0;
                                _pageVelocity = 0.0;
                                if (widget.onScrubEnd != null) {
                                  final pc = widget.pageController;
                                  final page =
                                      (pc != null && pc.hasClients)
                                          ? pc.page
                                          : null;
                                  // Snap back via spring if the pill rubber-banded past an edge
                                  if (page == null ||
                                      (page - target).abs() < 0.01) {
                                    _springTo(
                                      target.toDouble(),
                                      velocity: velocitySlots * 0.65,
                                    );
                                  }
                                  widget.onScrubEnd!(target);
                                } else {
                                  _springTo(
                                    target.toDouble(),
                                    velocity: velocitySlots * 0.65,
                                  );
                                  if (target != widget.index) {
                                    widget.onChanged(target);
                                  } else {
                                    Haptics.tick();
                                  }
                                }
                              },
                              onHorizontalDragCancel: () {
                                _dragging = false;
                                _dragVelocity = 0.0;
                                _pageVelocity = 0.0;
                                _pressController.reverse();
                                final target = _posController.value
                                    .round()
                                    .clamp(0, count - 1);
                                if (widget.onScrubEnd != null) {
                                  final pc = widget.pageController;
                                  final page =
                                      (pc != null && pc.hasClients)
                                          ? pc.page
                                          : null;
                                  if (page == null ||
                                      (page - target).abs() < 0.01) {
                                    _springTo(target.toDouble());
                                  }
                                  widget.onScrubEnd!(target);
                                } else {
                                  _springTo(widget.index.toDouble());
                                }
                              },
                              child: AnimatedBuilder(
                                animation: Listenable.merge([
                                  _posController,
                                  _pressController,
                                ]),
                                builder: (context, _) {
                                  final center = _posController.value;
                                  final velocity = _dragging
                                      ? _dragVelocity
                                      : (_posController.isAnimating
                                            ? _posController.velocity
                                            : _pageVelocity);
                                  final speed = velocity.abs();
                                  final pressT = Curves.easeOutCubic.transform(
                                    _pressController.value,
                                  );

                                  // Gentle velocity-coupled stretch & squash
                                  final stretch = (speed * 0.028).clamp(
                                    0.0,
                                    0.30,
                                  );
                                  final dir = velocity >= 0 ? 1.0 : -1.0;
                                  final leadExpand = stretch * 0.65;
                                  final trailExpand = stretch * 0.35;
                                  final leftSlot =
                                      center -
                                      (dir >= 0 ? trailExpand : leadExpand);
                                  final rightSlot =
                                      center +
                                      1.0 +
                                      (dir >= 0 ? leadExpand : trailExpand);

                                  final leftPx = (leftSlot * slotWidth).clamp(
                                    -slotWidth * 0.08,
                                    constraints.maxWidth - slotWidth * 0.92,
                                  );
                                  final rightPx = (rightSlot * slotWidth).clamp(
                                    slotWidth * 0.92,
                                    constraints.maxWidth + slotWidth * 0.08,
                                  );
                                  final widthPx = math.max(
                                    slotWidth * 0.92,
                                    rightPx - leftPx,
                                  );
                                  final vInset =
                                      (stretch * 4.0 - pressT * 1.4).clamp(
                                        -1.0,
                                        4.0,
                                      );
                                  final lift = (pressT * 0.8 + stretch * 1.6)
                                      .clamp(0.0, 1.0);

                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      // Pure, clean translucent sliding glass pill
                                      Positioned(
                                        left: leftPx,
                                        top: vInset,
                                        width: widthPx,
                                        height: innerHeight - vInset * 2,
                                        child: Transform.scale(
                                          scale: lerpDouble(
                                            1.0,
                                            1.04,
                                            pressT,
                                          )!,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  p.navIndicatorTop.withValues(
                                                    alpha: lerpDouble(
                                                      p.navIndicatorTop.a,
                                                      0.55,
                                                      lift,
                                                    )!,
                                                  ),
                                                  p.navIndicatorBottom
                                                      .withValues(
                                                        alpha: lerpDouble(
                                                          p
                                                              .navIndicatorBottom
                                                              .a,
                                                          0.36,
                                                          lift,
                                                        )!,
                                                      ),
                                                ],
                                              ),
                                              border: Border.all(
                                                color: p.navIndicatorBorder,
                                                width: 0.9,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(
                                                        alpha: lerpDouble(
                                                          0.055,
                                                          0.095,
                                                          lift,
                                                        )!,
                                                      ),
                                                  blurRadius: lerpDouble(
                                                    10,
                                                    16,
                                                    lift,
                                                  )!,
                                                  offset: Offset(
                                                    0,
                                                    lerpDouble(
                                                      2.0,
                                                      4.0,
                                                      lift,
                                                    )!,
                                                  ),
                                                  spreadRadius: -2,
                                                ),
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.025),
                                                  blurRadius: 2,
                                                  offset: const Offset(0, 0.5),
                                                ),
                                              ],
                                            ),
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  stops: const [0.0, 0.45, 1.0],
                                                  colors: [
                                                    Colors.white.withValues(
                                                      alpha: lerpDouble(
                                                        0.28,
                                                        0.48,
                                                        lift,
                                                      )!,
                                                    ),
                                                    Colors.white.withValues(
                                                      alpha: lerpDouble(
                                                        0.06,
                                                        0.14,
                                                        lift,
                                                      )!,
                                                    ),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Continuous proximity-reactive destinations
                                      Row(
                                        children: [
                                          for (final (i, item)
                                              in widget.items.indexed)
                                            Expanded(
                                              child: _LiquidTabSlot(
                                                item: item,
                                                focus: Curves.easeOutCubic
                                                    .transform(
                                                      (1.0 -
                                                              (center - i)
                                                                  .abs())
                                                          .clamp(0.0, 1.0),
                                                    ),
                                                pressed: _pressedIndex == i,
                                                activeFg: p.navActiveFg,
                                                inactiveFg: p.navInactiveFg,
                                                onPressChanged: (down) {
                                                  setState(
                                                    () => _pressedIndex =
                                                        down ? i : null,
                                                  );
                                                  if (!_dragging) {
                                                    if (down) {
                                                      _pressController
                                                          .forward();
                                                    } else {
                                                      _pressController
                                                          .reverse();
                                                    }
                                                  }
                                                },
                                                onTap: () {
                                                  if (i == widget.index) {
                                                    Haptics.tick();
                                                    _springTo(
                                                      i.toDouble(),
                                                      velocity: 1.5,
                                                    );
                                                    return;
                                                  }
                                                  widget.onChanged(i);
                                                },
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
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
        ),
      ),
    );
  }
}

class _LiquidTabSlot extends StatelessWidget {
  final LiquidTabItem item;
  final double focus;
  final bool pressed;
  final Color activeFg;
  final Color inactiveFg;
  final ValueChanged<bool> onPressChanged;
  final VoidCallback onTap;

  const _LiquidTabSlot({
    required this.item,
    required this.focus,
    required this.pressed,
    required this.activeFg,
    required this.inactiveFg,
    required this.onPressChanged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = Color.lerp(inactiveFg, activeFg, focus) ?? activeFg;
    final iconScale = lerpDouble(0.95, 1.08, focus)!;
    final iconOffsetY = lerpDouble(0.4, -0.8, focus)!;
    final isActive = focus > 0.5;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => onPressChanged(true),
      onTapUp: (_) => onPressChanged(false),
      onTapCancel: () => onPressChanged(false),
      onTap: onTap,
      child: AnimatedScale(
        scale: pressed ? 0.93 : 1.0,
        duration: Duration(milliseconds: pressed ? 85 : 220),
        curve: pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.translate(
                offset: Offset(0, iconOffsetY),
                child: Transform.scale(
                  scale: iconScale,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.88, end: 1.0).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          isActive ? item.activeIcon : item.icon,
                          key: ValueKey(isActive),
                          size: 21,
                          color: fg,
                        ),
                        if (item.badge)
                          Positioned(
                            right: -3,
                            top: -2,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: paletteOf(context).danger,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: paletteOf(context).elevated,
                                  width: 1.2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 1.5),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.15,
                  letterSpacing: lerpDouble(0.1, 0.2, focus),
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
