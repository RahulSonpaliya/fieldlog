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
                '${controller.waiting} pending across all days',
                style: type(17),
              ),
              Text(
                'Visits stay on this phone. The demo server runs locally. Pending visits retry on reconnect, on launch and every 15 seconds while open.',
                style: type(15, muted, FontWeight.w400),
              ),
              gap,
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Simulate offline'),
                value: controller.simulate,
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
              if (!controller.connected)
                const Text('No network connection detected.'),
              gap,
              FilledButton(
                onPressed:
                    controller.online &&
                        !controller.busy &&
                        (controller.waiting > 0 || controller.failed)
                    ? controller.sync
                    : null,
                child: Text(
                  controller.busy
                      ? 'Syncing…'
                      : controller.failed
                      ? 'Retry now'
                      : controller.waiting == 0
                      ? 'All synced'
                      : 'Sync now',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
