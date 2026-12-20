import 'package:flutter/material.dart';

import '../style.dart';
import '../visits_controller.dart';
import 'sync_sheet.dart';

class DaySummary extends StatelessWidget {
  const DaySummary(this.controller, {super.key});
  final VisitsController controller;
  String get status {
    if (controller.readFailed) return 'Visit list unavailable';
    if (!controller.online) return 'Saved locally · Sync when online';
    if (controller.failed) return 'Sync interrupted · Retry';
    if (controller.busy) return 'Syncing visits…';
    return controller.waiting > 0
        ? 'Waiting to sync'
        : 'Everything is up to date';
  }

  @override
  Widget build(BuildContext context) {
    final today = controller.visits;
    final count = today.where((visit) => visit.synced).length;
    return Material(
      color: ink,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showSync(context, controller),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  metric(today.length, 'Total', Colors.white),
                  metric(count, 'Synced', mint),
                  metric(today.length - count, 'Pending', gold),
                ],
              ),
              const Divider(color: Colors.white24, height: 26),
              Row(
                children: [
                  Icon(
                    controller.failed
                        ? Icons.error_outline
                        : Icons.cloud_sync_outlined,
                    color: mint,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      status,
                      style: type(13, Colors.white, FontWeight.w500),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: mint, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget metric(int n, String label, Color color) => Expanded(
    child: Column(
      children: [
        Text('$n', style: type(31, color, FontWeight.w700)),
        Text(label, style: type(13, color)),
      ],
    ),
  );
}
