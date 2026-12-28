import 'package:flutter/material.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../domain/seat_status.dart';

class BusSeatTile extends StatefulWidget {
  final SeatStatus seat;
  final bool selected;
  final bool readOnly;
  final VoidCallback? onTap;

  const BusSeatTile({
    super.key,
    required this.seat,
    required this.selected,
    required this.readOnly,
    this.onTap,
  });

  @override
  State<BusSeatTile> createState() => _BusSeatTileState();
}

class _BusSeatTileState extends State<BusSeatTile> {
  bool _pressed = false;

  ({Color bg, Color fg, Color border}) _colors() {
    final s = widget.seat;
    final sel = widget.selected;
    if (sel) {
      return (bg: AppColors.primary, fg: Colors.white, border: AppColors.primary);
    }
    return switch (s.status) {
      'available' => (
          bg: AppColors.seatAvailable,
          fg: AppColors.seatAvailableText,
          border: AppColors.seatAvailableText
        ),
      'reserved' => (
          bg: AppColors.seatReserved,
          fg: AppColors.seatReservedText,
          border: AppColors.seatReservedText
        ),
      'locked' => (bg: AppColors.seatLocked, fg: AppColors.seatLockedText, border: AppColors.seatLockedText),
      _ => (bg: AppColors.seatInactive, fg: AppColors.mutedLight, border: AppColors.seatInactive),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = _colors();
    final enabled = widget.onTap != null;
    final status = widget.selected ? 'selected' : widget.seat.status;
    return Semantics(
        // "Seat 12, available": colour alone says nothing to a screen reader.
        label: context.tr('seatMap.seatLabel', {
          'number': '${widget.seat.number}',
          'status': context.tr('seatMap.$status'),
        }),
        button: true,
        enabled: enabled,
        selected: widget.selected,
        onTap: widget.onTap,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: AnimatedScale(
            scale: _pressed ? 0.92 : 1,
            duration: const Duration(milliseconds: 100),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                onHighlightChanged: enabled ? (v) => setState(() => _pressed = v) : null,
                borderRadius: BorderRadius.circular(12),
                child: Ink(
                  height: 52,
                  decoration: BoxDecoration(
                    color: c.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: c.border,
                      width: widget.selected ? 2 : 1.2,
                    ),
                    boxShadow: widget.selected
                        ? [
                            BoxShadow(
                                color: AppColors.primary.withValues(alpha: .28),
                                blurRadius: 8,
                                offset: const Offset(0, 3))
                          ]
                        : enabled
                            ? [
                                BoxShadow(
                                    color: c.border.withValues(alpha: .12),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2))
                              ]
                            : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.event_seat_rounded,
                        size: 22,
                        color: widget.selected ? Colors.white : c.fg.withValues(alpha: enabled ? 1 : .55),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${widget.seat.number}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: widget.selected ? Colors.white : c.fg,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ));
  }
}
