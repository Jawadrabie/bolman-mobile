import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/di/app_dependencies.dart';
import '../../app/i18n/l10n.dart';
import '../../data/demo/demo_network.dart';
import '../../data/demo/demo_seed.dart';
import '../auth/presentation/auth_cubit.dart';

/// One-tap logins and network simulation. Renders nothing in real builds.
class DemoLoginPanel extends StatelessWidget {
  const DemoLoginPanel({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.read<DemoControls?>() == null) return const SizedBox.shrink();
    void login(String email) => context.read<AuthCubit>().login(email, DemoAccounts.password);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('demo.title'), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('demo-login-passenger'),
            onPressed: () => login(DemoAccounts.passengerEmail),
            icon: const Icon(Icons.person_outline),
            label: Text(context.tr('demo.passenger')),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('demo-login-driver'),
            onPressed: () => login(DemoAccounts.driverEmail),
            icon: const Icon(Icons.directions_bus_outlined),
            label: Text(context.tr('demo.driver')),
          ),
        ],
      ),
    );
  }
}

class DemoNetworkTile extends StatelessWidget {
  const DemoNetworkTile({super.key});

  @override
  Widget build(BuildContext context) {
    final demo = context.read<DemoControls?>();
    if (demo == null) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: demo.network.mode,
      builder: (context, mode, _) => ListTile(
        leading: const Icon(Icons.network_check),
        title: Text(context.tr('demo.network')),
        trailing: DropdownButton<DemoNetworkMode>(
          value: mode,
          onChanged: (m) => demo.network.mode.value = m ?? mode,
          items: [
            for (final m in DemoNetworkMode.values)
              DropdownMenuItem(value: m, child: Text(context.tr('demo.network.${m.name}'))),
          ],
        ),
      ),
    );
  }
}

/// Stands in for the camera, which emulators do not have.
class DemoScanBar extends StatelessWidget {
  const DemoScanBar({super.key, required this.onCode});
  final ValueChanged<String> onCode;

  @override
  Widget build(BuildContext context) {
    final store = context.read<DemoControls?>()?.store;
    if (store == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Wrap(
        spacing: 8,
        children: [
          for (final kind in DemoScanSample.values)
            ActionChip(
              label: Text(context.tr('demo.scan.${kind.name}')),
              onPressed: () => onCode(sampleTicketToken(store, kind) ?? 'no-ticket-left'),
            ),
        ],
      ),
    );
  }
}
