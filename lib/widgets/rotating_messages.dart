import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Cycles through fun messages while something slow is happening.
class RotatingMessages extends StatefulWidget {
  const RotatingMessages({
    super.key,
    required this.messages,
    this.interval = const Duration(seconds: 4),
    this.style,
  });

  final List<String> messages;
  final Duration interval;
  final TextStyle? style;

  @override
  State<RotatingMessages> createState() => _RotatingMessagesState();
}

class _RotatingMessagesState extends State<RotatingMessages> {
  late final Timer _timer;
  var _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) {
      if (mounted) {
        setState(() => _index = (_index + 1) % widget.messages.length);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.3),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: Text(
        widget.messages[_index],
        key: ValueKey(_index),
        textAlign: TextAlign.center,
        style:
            widget.style ??
            const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
  }
}
