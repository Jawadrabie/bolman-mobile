import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app/i18n/l10n.dart';
import '../app/theme.dart';
import '../core/app_failure.dart';

/// UI strings follow ar/en, but dates, times, and amounts always use Western digits (0-9).
const westernDigitsLocale = 'en';

String formatDateTime(DateTime d, [String? locale]) =>
    DateFormat('yyyy/MM/dd HH:mm', westernDigitsLocale).format(d);

/// Home offer / nearest-trip cards — Western numerals.
String formatHomeCardDateTime(DateTime d) => DateFormat('dd MMM yyyy · HH:mm', westernDigitsLocale).format(d);

/// Search bar & summaries — Western numerals (dd/MM/yyyy).
String formatSearchDate(DateTime d) => DateFormat('dd/MM/yyyy', westernDigitsLocale).format(d);

String formatHomeCardTime(DateTime d) => DateFormat('HH:mm', westernDigitsLocale).format(d);

String formatHomeCardDate(DateTime d) => DateFormat('dd MMM', westernDigitsLocale).format(d);

String formatTripDuration(DateTime departure, DateTime arrival, String locale) {
  final diff = arrival.difference(departure);
  if (diff.isNegative) return '—';
  final hours = diff.inHours;
  final minutes = diff.inMinutes % 60;
  if (locale == 'en') {
    if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
    if (hours > 0) return '${hours}h';
    return '${minutes}m';
  }
  if (hours > 0 && minutes > 0) return '$hours س $minutes د';
  if (hours > 0) return '$hours ساعة';
  return '$minutes دقيقة';
}

String formatNumber(num v) => NumberFormat.decimalPattern(westernDigitsLocale).format(v);

String formatMoney(num v, L10n l10n) => '${formatNumber(v)} ${l10n.t('common.currency')}';

/// Message for [error], which may be an [AppFailure] or anything thrown.
String mapError(Object error, L10n l10n) => l10n.t(AppFailure.from(error).messageKey);

Future<int?> pickRating(BuildContext context) {
  final l10n = L10n.of(context);
  return showDialog<int>(
    context: context,
    builder: (ctx) {
      int stars = 5;
      return StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(l10n.t('passenger.rateTrip')),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (i) => IconButton(
                onPressed: () => set(() => stars = i + 1),
                icon: Icon(
                  i < stars ? Icons.star : Icons.star_border,
                  color: Theme.of(ctx).colorScheme.primary,
                  size: 36,
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.t('common.cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, stars), child: Text(l10n.t('common.confirm'))),
          ],
        ),
      );
    },
  );
}

Widget starRatingRow(int value, {double size = 18}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      5,
      (index) => Icon(
        index < value ? Icons.star_rounded : Icons.star_border_rounded,
        color: AppColors.accent,
        size: size,
      ),
    ),
  );
}

bool canCancelBooking(String status) => status == 'confirmed' || status == 'pending';

bool canModifyBooking(String status) => status == 'confirmed' || status == 'pending';

/// A booking whose payment never completed. Such a booking holds no seats and
/// no tickets, so it must be paid before it can be modified.
bool bookingNeedsPayment(String status, String paymentStatus) =>
    status == 'pending' || paymentStatus == 'pending' || paymentStatus == 'failed';
