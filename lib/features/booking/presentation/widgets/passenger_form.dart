import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../shared/cards.dart';
import '../../domain/booking.dart';
import '../../domain/passenger_rules.dart';

/// Text fields of one passenger.
class PassengerFields {
  PassengerFields([BookingPassenger? p])
      : name = TextEditingController(text: p?.fullName),
        phone = TextEditingController(text: p?.phone),
        nationalId = TextEditingController(text: p?.nationalId);

  final TextEditingController name, phone, nationalId;

  PassengerDraft toDraft() {
    final number = phone.text.trim();
    return PassengerDraft(
      fullName: name.text.trim(),
      phone: number.isEmpty ? null : number,
      nationalId: nationalId.text.trim(),
    );
  }

  void dispose() {
    name.dispose();
    phone.dispose();
    nationalId.dispose();
  }
}

/// Shared by the new-booking and modify-booking forms.
class PassengerFormCard extends StatelessWidget {
  const PassengerFormCard({super.key, required this.number, required this.fields});

  final int number;
  final PassengerFields fields;

  @override
  Widget build(BuildContext context) {
    FormFieldValidator<String> translated(String? Function(String?) rule) => (value) {
          final key = rule(value);
          return key == null ? null : context.tr(key);
        };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary.withValues(alpha: .12),
                child: Text(
                  '$number',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.tr('passenger.passengerN', {'n': '$number'}),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: fields.name,
            keyboardType: TextInputType.name,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\u0600-\u06FFa-zA-Z\s]'))],
            validator: translated(PassengerRules.name),
            decoration: InputDecoration(
              labelText: context.tr('passenger.name'),
              hintText: context.tr('passengerForm.nameHint'),
              prefixIcon: const Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: fields.phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(PassengerRules.phoneLength),
            ],
            validator: translated(PassengerRules.phone),
            decoration: InputDecoration(
              labelText: context.tr('passenger.phoneOptional'),
              hintText: '09xxxxxxxx',
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: fields.nationalId,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(PassengerRules.nationalIdLength),
            ],
            validator: translated(PassengerRules.nationalId),
            decoration: InputDecoration(
              labelText: context.tr('passenger.nationalId'),
              hintText: context.tr('passengerForm.nationalIdHint'),
              prefixIcon: const Icon(Icons.badge_outlined),
            ),
          ),
        ],
      ),
    );
  }
}

class TicketModeSelector extends StatelessWidget {
  const TicketModeSelector({super.key, required this.mode, required this.onChanged});

  final String mode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => AppCard(
        child: RadioGroup<String>(
          groupValue: mode,
          onChanged: (v) => onChanged(v ?? mode),
          child: Column(
            children: [
              RadioListTile<String>(
                value: 'group',
                title: Text(context.tr('ticketMode.group')),
                subtitle: Text(context.tr('ticketMode.groupHint')),
              ),
              RadioListTile<String>(value: 'individual', title: Text(context.tr('ticketMode.individual'))),
            ],
          ),
        ),
      );
}
