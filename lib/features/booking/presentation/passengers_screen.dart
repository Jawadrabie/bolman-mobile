import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../shared/bottom_action_bar.dart';
import '../../../shared/widgets.dart';
import '../domain/booking_args.dart';
import '../domain/booking_draft.dart';
import 'widgets/booking_steps.dart';
import 'widgets/passenger_form.dart';
import 'widgets/seat_hold_banner.dart';

class PassengersScreen extends StatefulWidget {
  final PassArgs args;
  const PassengersScreen({super.key, required this.args});

  @override
  State<PassengersScreen> createState() => _PassengersScreenState();
}

class _PassengersScreenState extends State<PassengersScreen> {
  final _formKey = GlobalKey<FormState>();
  late final List<PassengerFields> _passengers = [for (final _ in widget.args.seats) PassengerFields()];
  String _mode = 'group';

  @override
  void dispose() {
    for (final p in _passengers) {
      p.dispose();
    }
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) {
      showAppSnack(context, context.tr('passengerForm.fixErrors'), type: AppSnackType.error);
      return;
    }
    final args = widget.args;
    context.push(
      '/payment',
      extra: BookingDraft(
        trip: args.trip,
        from: args.from,
        to: args.to,
        seats: args.seats,
        passengers: [for (final p in _passengers) p.toDraft()],
        mode: _mode,
        heldUntil: args.heldUntil,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('passenger.passengerData')), leading: const BackButton()),
        body: SeatHoldBanner(
          until: widget.args.heldUntil,
          builder: (context, expired) => Column(
            children: [
              Expanded(
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  // Not a lazy list: every passenger field must exist to be validated.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: Column(children: [
                      const BookingSteps(current: 1),
                      TicketModeSelector(mode: _mode, onChanged: (m) => setState(() => _mode = m)),
                      for (final (i, p) in _passengers.indexed) PassengerFormCard(number: i + 1, fields: p),
                    ]),
                  ),
                ),
              ),
              BottomActionBar(
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: expired ? null : _continue,
                    child: Text(context.tr('passenger.continuePayment')),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
