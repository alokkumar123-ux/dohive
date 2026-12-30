import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Duration motionDuration(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = math.min(index, 4) * 0.09;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motionDuration(context, 420),
      curve: Interval(delay, 1, curve: Curves.easeOutCubic),
      builder: (_, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - progress)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class VelocityTilt extends StatefulWidget {
  const VelocityTilt({super.key, required this.child});

  final Widget child;

  @override
  State<VelocityTilt> createState() => _VelocityTiltState();
}

class _VelocityTiltState extends State<VelocityTilt> {
  Duration? _previous;
  double _tilt = 0;

  void _reset(PointerEvent event) => setState(() {
    _previous = null;
    _tilt = 0;
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return Listener(
      onPointerDown: (event) => _previous = event.timeStamp,
      onPointerMove: (event) {
        final elapsed =
            (event.timeStamp - (_previous ?? event.timeStamp)).inMilliseconds;
        _previous = event.timeStamp;
        final velocity = event.delta.dy / math.max(elapsed, 1);
        setState(() => _tilt = (velocity * 0.009).clamp(-0.025, 0.025));
      },
      onPointerUp: _reset,
      onPointerCancel: _reset,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _tilt),
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        builder: (_, angle, child) =>
            Transform.rotate(angle: angle, child: child),
        child: widget.child,
      ),
    );
  }
}

class ProgressAction extends StatelessWidget {
  const ProgressAction({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    required this.color,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: busy ? 1 : 0),
        duration: motionDuration(context, 240),
        curve: Curves.easeInOutCubic,
        builder: (_, value, child) => Center(
          child: FractionallySizedBox(
            widthFactor: 1 - .12 * value,
            child: SizedBox(
              height: 52 - 36 * value,
              child: Material(
                color: color,
                borderRadius: BorderRadius.circular(16 + 12 * value),
                clipBehavior: Clip.antiAlias,
                child: busy || value > .12
                    ? Semantics(
                        label: '$label in progress',
                        child: LinearProgressIndicator(
                          backgroundColor: color,
                          color: Colors.white,
                        ),
                      )
                    : InkWell(
                        onTap: onPressed,
                        child: Center(
                          child: Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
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

class SquashSwitch extends StatelessWidget {
  const SquashSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value ? 1 : 0),
    duration: motionDuration(context, 260),
    builder: (_, progress, child) {
      final squash = math.sin(progress * math.pi);
      return Transform.scale(
        scaleX: 1 + squash * .12,
        scaleY: 1 - squash * .12,
        child: child,
      );
    },
    child: Switch.adaptive(value: value, onChanged: onChanged),
  );
}

class RollingNumber extends StatelessWidget {
  const RollingNumber({super.key, required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: motionDuration(context, 240),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .65),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text('$value', key: ValueKey(value), style: style),
    ),
  );
}

class HoldToConfirm extends StatefulWidget {
  const HoldToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
  });

  final String label;
  final VoidCallback onConfirmed;

  @override
  State<HoldToConfirm> createState() => _HoldToConfirmState();
}

class _HoldToConfirmState extends State<HoldToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 650),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _confirm();
      });
  bool _confirmed = false;
  int? _pointer;

  void _confirm() {
    if (_confirmed) return;
    _confirmed = true;
    HapticFeedback.mediumImpact();
    widget.onConfirmed();
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    hint: 'Hold to confirm',
    onTap: _confirm,
    excludeSemantics: true,
    child: FocusableActionDetector(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _confirm();
            return null;
          },
        ),
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if (_pointer != null || _confirmed) return;
          _pointer = event.pointer;
          _hold.forward(from: 0);
        },
        onPointerUp: (event) => _cancelHold(event.pointer),
        onPointerCancel: (event) => _cancelHold(event.pointer),
        onPointerMove: (event) {
          if (event.pointer != _pointer) return;
          final box = context.findRenderObject() as RenderBox;
          if (!(Offset.zero & box.size).contains(event.localPosition)) {
            _cancelHold(event.pointer);
          }
        },
        child: AnimatedBuilder(
          animation: _hold,
          builder: (_, _) => SizedBox(
            height: 52,
            child: Stack(
              fit: StackFit.expand,
              children: [
                LinearProgressIndicator(
                  value: _hold.value,
                  backgroundColor: Colors.transparent,
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: .2),
                ),
                Center(
                  child: Text(
                    'Hold to ${widget.label.toLowerCase()}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  void _cancelHold(int pointer) {
    if (pointer != _pointer) return;
    _pointer = null;
    _hold.reset();
  }
}
