import 'package:flutter/material.dart';

import '../style.dart';
import '../visits_controller.dart';

void showSync(BuildContext context, VisitsController controller) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sync status', style: type(25)),
              gap,
              Text(
                controller.state.readFailed
                    ? 'Visit count unavailable'
                    : '${controller.state.waiting} pending across all days',
                style: type(17),
              ),
              Text(
                'Visits stay on this phone. The demo server runs locally. Pending visits retry on reconnect, on launch and every ${controller.retryInterval.inSeconds} seconds while open.',
                style: type(15, muted, FontWeight.w400),
              ),
              gap,
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Simulate offline'),
                value: controller.state.simulate,
                onChanged: (v) async {
                  try {
                    await controller.setSimulation(v);
                  } catch (_) {
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Could not save setting')),
                      );
                    }
                  }
                },
              ),
              if (controller.failureSwitch case final control?)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Fail next sync attempt'),
                  subtitle: const Text(
                    'The demo server will reject one delivery, then accept retries.',
                  ),
                  value: control.armed,
                  onChanged: controller.simulateFailure,
                ),
              if (!controller.state.connected)
                const Text('No network connection detected.'),
              gap,
              FilledButton(
                onPressed:
                    !controller.state.readFailed &&
                        controller.state.online &&
                        !controller.state.busy &&
                        (controller.state.waiting > 0 ||
                            controller.state.failed)
                    ? controller.sync
                    : null,
                child: Text(_buttonText(controller)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _buttonText(VisitsController controller) {
  final state = controller.state;
  if (state.readFailed) return 'Refresh visits first';
  if (state.busy) return 'Syncing…';
  if (state.waiting == 0 && !state.failed) return 'All synced';
  if (!state.online) return 'Waiting for connection';
  return state.failed ? 'Retry now' : 'Sync now';
}
