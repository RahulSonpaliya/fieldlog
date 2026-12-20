import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'style.dart';
import 'visits_controller.dart';
import 'visit_form.dart';
import 'widgets/day_summary.dart';
import 'widgets/shop_art.dart';
import 'widgets/sync_sheet.dart';
import 'widgets/visit_card.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen(this.controller, {super.key});
  final VisitsController controller;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final today = controller.visits;
        final now = controller.date;
        return Scaffold(
          bottomNavigationBar: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: FilledButton.icon(
              icon: const Icon(Icons.add_rounded, size: 25),
              label: const Text('Log visit'),
              onPressed: () async {
                final saved = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VisitForm(onSave: controller.save),
                  ),
                );
                if (saved == true && context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('Visit saved on this phone'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                }
              },
            ),
          ),
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    const Icon(Icons.route_rounded, color: green, size: 29),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Fieldlog',
                            style: type(21, ink, FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showSync(context, controller),
                      style: TextButton.styleFrom(
                        backgroundColor: controller.online
                            ? const Color(0xffdef1e4)
                            : const Color(0xffffedc7),
                        foregroundColor: controller.online
                            ? green
                            : const Color(0xff82500e),
                      ),
                      icon: Icon(
                        controller.online
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_off_outlined,
                        size: 18,
                      ),
                      label: Text(controller.online ? 'Online' : 'Offline'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  DateFormat('EEEE, d MMMM').format(now),
                  style: type(14, muted),
                ),
                Text('Today’s visits', style: type(33, ink, FontWeight.w800)),
                gap,
                DaySummary(controller),
                if (controller.readFailed)
                  TextButton(
                    onPressed: controller.reload,
                    child: const Text('Could not refresh visits. Retry'),
                  ),
                const SizedBox(height: 26),
                if (today.isEmpty) ...[
                  const SizedBox(height: 16),
                  const Center(
                    child: CustomPaint(
                      size: Size(166, 119),
                      painter: ShopArt(),
                    ),
                  ),
                  gap,
                  Center(child: Text('No visits yet', style: type(22))),
                  const SizedBox(height: 6),
                  Text(
                    'Log your first shop visit.\nYou can save it even when offline.',
                    textAlign: TextAlign.center,
                    style: type(15, muted, FontWeight.w400),
                  ),
                ] else ...[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text('Visit history', style: type(18)),
                      Text('Newest first', style: type(13, muted)),
                    ],
                  ),
                  gap,
                  for (final visit in today)
                    VisitCard(
                      key: ValueKey(visit.id),
                      visit: visit,
                      sendingId: controller.sending,
                      failed: controller.failed,
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
