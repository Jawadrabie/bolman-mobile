import 'package:flutter/material.dart';

import '../../../../app/i18n/l10n.dart';
import '../../domain/trip_query_parser.dart';

/// Free-text search. [onSubmit] returns false when nothing was understood.
class SmartSearchField extends StatefulWidget {
  const SmartSearchField({super.key, required this.onSubmit});
  final Future<bool> Function(String text) onSubmit;

  @override
  State<SmartSearchField> createState() => _SmartSearchFieldState();
}

class _SmartSearchFieldState extends State<SmartSearchField> {
  final _text = TextEditingController();
  bool _busy = false;
  bool _notUnderstood = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final understood = await widget.onSubmit(_text.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _notUnderstood = !understood;
    });
  }

  @override
  Widget build(BuildContext context) => TextField(
        key: const Key('smart-search'),
        controller: _text,
        maxLength: TripQueryParser.maxInputLength,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          counterText: '',
          labelText: context.tr('smartSearch.label'),
          hintText: context.tr('smartSearch.hint'),
          errorText: _notUnderstood ? context.tr('smartSearch.notUnderstood') : null,
          errorMaxLines: 2,
          suffixIcon: IconButton(
            tooltip: context.tr('passenger.search'),
            onPressed: _busy ? null : _submit,
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
        ),
      );
}
