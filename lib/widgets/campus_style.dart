import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

abstract final class CampusColors {
  static const background = Color(0xFFF6F8F7);
  static const surface = Colors.white;
  static const muted = Color(0xFFEEF1EF);
  static const border = Color(0xFFDBE2DE);
  static const borderStrong = Color(0xFF8A938E);
  static const ink = Color(0xFF1B1F1D);
  static const secondaryInk = Color(0xFF55605A);
  static const tertiaryInk = Color(0xFF65706A);
  static const disabledInk = Color(0xFF9AA39E);
  static const error = Color(0xFFB7372C);
  static const errorSoft = Color(0xFFFCE9E5);
  static const primary = Color(0xFF0E8068);
  static const primarySoft = Color(0xFFE3F4EE);
  static const onPrimarySoft = Color(0xFF0B6B57);
}

class CampusIcon extends StatelessWidget {
  const CampusIcon(this.name, {this.size = 20, this.color, super.key});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/$name.svg',
    width: size,
    height: size,
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color!, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}

class CampusBackButton extends StatelessWidget {
  const CampusBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    padding: const EdgeInsets.only(left: 16),
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    icon: const CampusIcon('back'),
    onPressed: () => Navigator.of(context).maybePop(),
  );
}

class CampusBookmarkButton extends StatelessWidget {
  const CampusBookmarkButton({
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: selected ? '북마크 해제' : '북마크 저장',
    isSelected: selected,
    onPressed: () {
      HapticFeedback.selectionClick();
      onPressed();
    },
    icon: CampusPop(
      active: selected,
      child: CampusIcon(selected ? 'bookmark-selected' : 'bookmark'),
    ),
  );
}

/// Swaps an icon with a short scale-and-fade so a toggle visibly answers the
/// tap; it never animates from nothing, and it is skipped when the system asks
/// for reduced motion.
class CampusPop extends StatelessWidget {
  const CampusPop({required this.active, required this.child, super.key});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.8, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(active), child: child),
    );
  }
}

/// The heart, with the app's one signature moment: when a like lands the heart
/// pops and a ring of dots bursts from it once. Unliking only swaps the icon,
/// and reduced motion skips the burst.
class CampusLikeIcon extends StatefulWidget {
  const CampusLikeIcon({required this.liked, super.key});

  final bool liked;

  @override
  State<CampusLikeIcon> createState() => _CampusLikeIconState();
}

class _CampusLikeIconState extends State<CampusLikeIcon>
    with SingleTickerProviderStateMixin {
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  static final _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.25,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.25,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 65,
    ),
  ]);

  @override
  void didUpdateWidget(CampusLikeIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.liked == oldWidget.liked) return;
    if (widget.liked && !MediaQuery.disableAnimationsOf(context)) {
      _burst.forward(from: 0);
    } else {
      _burst.value = 0;
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _burst,
    builder: (context, child) => CustomPaint(
      painter: _BurstPainter(_burst.value),
      child: Transform.scale(scale: _scale.evaluate(_burst), child: child),
    ),
    child: CampusPop(
      active: widget.liked,
      child: CampusIcon(widget.liked ? 'heart-selected' : 'heart'),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t);

  final double t;
  static const _color = Color(0xFFD4571F); // heart-selected.svg fill

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final center = size.center(Offset.zero);
    final spread = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * fade
      ..color = _color.withValues(alpha: 0.5 * fade);
    canvas.drawCircle(center, size.width * (0.4 + 0.5 * spread), ring);
    final dot = Paint()..color = _color.withValues(alpha: fade);
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3 - math.pi / 2;
      final distance = size.width * (0.5 + 0.55 * spread);
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * distance,
        2 * fade,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => oldDelegate.t != t;
}

/// A count that rolls up when it grows and down when it shrinks, so a new
/// like or comment reads as a change rather than a silent swap.
class CampusCount extends StatefulWidget {
  const CampusCount(this.value, {this.style, super.key});

  final int value;
  final TextStyle? style;

  @override
  State<CampusCount> createState() => _CampusCountState();
}

class _CampusCountState extends State<CampusCount> {
  bool _up = true;

  @override
  void didUpdateWidget(CampusCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) _up = widget.value > oldWidget.value;
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(
      '${widget.value}',
      key: ValueKey(widget.value),
      style: widget.style,
    );
    if (MediaQuery.disableAnimationsOf(context)) return text;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(widget.value);
        final direction = _up ? 1.0 : -1.0;
        return ClipRect(
          child: SlideTransition(
            position: Tween(
              begin: Offset(0, (incoming ? 0.7 : -0.7) * direction),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          ),
        );
      },
      child: text,
    );
  }
}

/// Fades and lifts content in once, when it first mounts, so new content
/// arrives instead of appearing; [delay] staggers siblings. Input is never
/// blocked, and reduced motion or [enabled] false shows it settled.
class CampusEntrance extends StatefulWidget {
  const CampusEntrance({
    required this.child,
    this.delay = Duration.zero,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final Duration delay;
  final bool enabled;

  @override
  State<CampusEntrance> createState() => _CampusEntranceState();
}

class _CampusEntranceState extends State<CampusEntrance>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 280);
  late final _controller = AnimationController(
    vsync: this,
    duration: _duration + widget.delay,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMicroseconds / (_duration + widget.delay).inMicroseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.enabled && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _progress,
    child: AnimatedBuilder(
      animation: _progress,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, 12 * (1 - _progress.value)),
        child: child,
      ),
      child: widget.child,
    ),
  );
}

class CampusChoice extends StatelessWidget {
  const CampusChoice({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Container(
          constraints: const BoxConstraints(minHeight: 36, minWidth: 54),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? CampusColors.primarySoft : CampusColors.surface,
            border: Border.all(
              color: selected
                  ? CampusColors.primary
                  : CampusColors.borderStrong,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              if (selected) const CampusIcon('check', size: 24),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? CampusColors.onPrimarySoft
                        : CampusColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class CampusStatus extends StatelessWidget {
  const CampusStatus({
    required this.title,
    required this.message,
    this.icon,
    this.iconSize = 48,
    this.actionLabel,
    this.onAction,
    this.actionWidth,
    super.key,
  });

  final String title;
  final String message;
  final String? icon;
  final double iconSize;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double? actionWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: CampusEntrance(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            if (icon case final name?) CampusIcon(name, size: iconSize),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: CampusColors.secondaryInk,
              ),
            ),
            if (actionLabel case final label?)
              Align(
                child: SizedBox(
                  width: actionWidth ?? double.infinity,
                  child: FilledButton(onPressed: onAction, child: Text(label)),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Flutter may break Korean between any two syllables ("들려주세 / 요.");
/// joining each word's characters with U+2060 keeps line breaks at spaces.
String keepWords(String text) =>
    text.replaceAll(RegExp(r'(?<=\S)(?=\S)', unicode: true), '\u2060');

Future<T?> showCampusSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: CampusColors.surface,
      barrierColor: const Color(0x730E1924),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: builder(context),
          ),
        ),
      ),
    );
