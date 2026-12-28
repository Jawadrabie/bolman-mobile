import 'package:flutter/material.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';

class SeatLegend extends StatelessWidget {
  const SeatLegend({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(Color bg, String label, {Color? border, Color? icon}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(5),
                  border: border != null ? Border.all(color: border, width: 1) : null,
                ),
                child: Icon(Icons.event_seat_rounded, size: 12, color: icon ?? border ?? bg),
              ),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        );
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        item(AppColors.seatAvailable, context.tr('seatMap.available'),
            border: AppColors.seatAvailableText, icon: AppColors.seatAvailableText),
        item(AppColors.primary, context.tr('seatMap.selected'), icon: Colors.white),
        item(AppColors.seatReserved, context.tr('seatMap.reserved'),
            border: AppColors.seatReservedText, icon: AppColors.seatReservedText),
        item(AppColors.seatLocked, context.tr('seatMap.locked'),
            border: AppColors.seatLockedText, icon: AppColors.seatLockedText),
        item(AppColors.seatInactive, context.tr('seatMap.inactive'), icon: AppColors.seatInactive),
      ],
    );
  }
}
