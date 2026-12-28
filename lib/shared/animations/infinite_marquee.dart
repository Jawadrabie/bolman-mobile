import 'package:flutter/material.dart';

/// Horizontally scrolling strip — infinite marquee for city names.
class InfiniteMarquee extends StatefulWidget {
  final List<String> items;
  final TextStyle? textStyle;
  final double height;
  final double speed;

  const InfiniteMarquee({
    super.key,
    required this.items,
    this.textStyle,
    this.height = 36,
    this.speed = 42,
  });

  @override
  State<InfiniteMarquee> createState() => _InfiniteMarqueeState();
}

class _InfiniteMarqueeState extends State<InfiniteMarquee> with SingleTickerProviderStateMixin {
  late final ScrollController _controller;
  late final AnimationController _anim;
  double _segmentWidth = 0;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 1));
    _anim.addListener(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _onTick() {
    if (!_controller.hasClients || _segmentWidth <= 0) return;
    final next = _controller.offset + widget.speed / 60;
    if (next >= _segmentWidth) {
      _controller.jumpTo(next - _segmentWidth);
    } else {
      _controller.jumpTo(next);
    }
  }

  void _start() {
    if (!mounted || widget.items.isEmpty) return;
    _anim.repeat();
  }

  @override
  void dispose() {
    _anim.removeListener(_onTick);
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return SizedBox(height: widget.height);

    final style = widget.textStyle ??
        TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.white.withValues(alpha: .88),
        );
    final separator = Text('  ·  ', style: style.copyWith(color: style.color?.withValues(alpha: .5)));

    Widget buildSegment() => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.items.length; i++) ...[
              if (i > 0) separator,
              Text(widget.items[i], style: style),
            ],
          ],
        );

    return SizedBox(
      height: widget.height,
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return NotificationListener<SizeChangedLayoutNotification>(
              onNotification: (_) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  final ctx = context;
                  // Measure one segment width via TextPainter
                  final painter = TextPainter(
                    text: TextSpan(
                      children: [
                        for (var i = 0; i < widget.items.length; i++) ...[
                          if (i > 0)
                            TextSpan(
                                text: '  ·  ',
                                style: style.copyWith(color: style.color?.withValues(alpha: .5))),
                          TextSpan(text: widget.items[i], style: style),
                        ],
                      ],
                    ),
                    textDirection: Directionality.of(ctx),
                    maxLines: 1,
                  )..layout();
                  setState(() => _segmentWidth = painter.width + 32);
                });
                return false;
              },
              child: SizeChangedLayoutNotifier(
                child: ListView(
                  controller: _controller,
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    buildSegment(),
                    const SizedBox(width: 32),
                    buildSegment(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
