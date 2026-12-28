import 'dart:async';

import 'package:flutter/material.dart';

/// Rotating typewriter text — cycles phrases with a blinking cursor.
class TypewriterRotatingText extends StatefulWidget {
  final List<String> phrases;
  final TextStyle? style;
  final Duration charDelay;
  final Duration pauseAfterComplete;
  final Duration deleteDelay;

  const TypewriterRotatingText({
    super.key,
    required this.phrases,
    this.style,
    this.charDelay = const Duration(milliseconds: 55),
    this.pauseAfterComplete = const Duration(milliseconds: 1800),
    this.deleteDelay = const Duration(milliseconds: 28),
  });

  @override
  State<TypewriterRotatingText> createState() => _TypewriterRotatingTextState();
}

class _TypewriterRotatingTextState extends State<TypewriterRotatingText> with SingleTickerProviderStateMixin {
  late final AnimationController _cursor;
  int _phraseIndex = 0;
  int _charIndex = 0;
  bool _deleting = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cursor = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))
      ..repeat(reverse: true);
    _scheduleTick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cursor.dispose();
    super.dispose();
  }

  void _scheduleTick() {
    _timer?.cancel();
    final phrase = widget.phrases.isEmpty ? '' : widget.phrases[_phraseIndex % widget.phrases.length];
    final delay = _deleting ? widget.deleteDelay : widget.charDelay;
    _timer = Timer(delay, () {
      if (!mounted) return;
      setState(() {
        if (!_deleting) {
          if (_charIndex < phrase.length) {
            _charIndex++;
          } else {
            _timer = Timer(widget.pauseAfterComplete, () {
              if (mounted) setState(() => _deleting = true);
              _scheduleTick();
            });
            return;
          }
        } else {
          if (_charIndex > 0) {
            _charIndex--;
          } else {
            _deleting = false;
            _phraseIndex = (_phraseIndex + 1) % widget.phrases.length;
          }
        }
      });
      _scheduleTick();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.phrases.isEmpty) return const SizedBox.shrink();
    final phrase = widget.phrases[_phraseIndex % widget.phrases.length];
    final visible = phrase.substring(0, _charIndex.clamp(0, phrase.length));
    final baseStyle = widget.style ?? Theme.of(context).textTheme.bodyMedium;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: Text(
            visible,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: baseStyle,
          ),
        ),
        FadeTransition(
          opacity: _cursor,
          child: Container(
            width: 2,
            height: (baseStyle?.fontSize ?? 14) + 2,
            margin: const EdgeInsetsDirectional.only(start: 2, bottom: 1),
            decoration: BoxDecoration(
              color: baseStyle?.color ?? Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ],
    );
  }
}
