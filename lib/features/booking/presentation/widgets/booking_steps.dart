import 'package:flutter/material.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../shared/step_indicator.dart';

/// Seats, passengers, payment, ticket.
class BookingSteps extends StatelessWidget {
  const BookingSteps({super.key, required this.current});
  final int current;

  @override
  Widget build(BuildContext context) => BookingStepIndicator(
        currentStep: current,
        labels: [
          context.tr('passenger.stepSeats'),
          context.tr('passenger.stepPassengers'),
          context.tr('passenger.stepPayment'),
          context.tr('passenger.stepTicket'),
        ],
      );
}
