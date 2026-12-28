import 'package:flutter/material.dart';

import '../app/i18n/l10n.dart';
import 'formatters.dart';

/// Tells the user that what they see was saved earlier.
class OfflineNote extends StatelessWidget {
  const OfflineNote({super.key, required this.savedAt});
  final DateTime savedAt;

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: ListTile(
          leading: const Icon(Icons.cloud_off_outlined),
          title: Text(context.tr('common.offlineNote', {'time': formatDateTime(savedAt)})),
        ),
      );
}
