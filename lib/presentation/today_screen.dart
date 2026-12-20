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
        final today = controller.state.visits;
        final now = controller.state.date;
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
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.route_rounded,
                            color: green,
                            size: 29,
                          ),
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
                              backgroundColor: controller.state.online
                                  ? const Color(0xffdef1e4)
                                  : const Color(0xffffedc7),
                              foregroundColor: controller.state.online
                                  ? green
                                  : const Color(0xff82500e),
                            ),
                            icon: Icon(
                              controller.state.online
                                  ? Icons.cloud_done_outlined
                                  : Icons.cloud_off_outlined,
                              size: 18,
                            ),
                            label: Text(
                              controller.state.online ? 'Online' : 'Offline',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        DateFormat('EEEE, d MMMM').format(now),
                        style: type(14, muted),
                      ),
                      Text(
                        'Today’s visits',
                        style: type(33, ink, FontWeight.w800),
                      ),
                      gap,
                      if (!controller.state.readFailed) DaySummary(controller),
                      if (controller.state.readFailed)
                        Column(
                          children: [
                            const Icon(
                              Icons.sync_problem_rounded,
                              size: 32,
                              color: green,
                            ),
                            gap,
                            Text('Could not refresh visits', style: type(19)),
                            const Text(
                              'Saved visits are still on this phone. Refresh to see the latest list.',
                              textAlign: TextAlign.center,
                            ),
                            TextButton.icon(
                              icon: const Icon(Icons.refresh),
                              onPressed: controller.reload,
                              label: const Text('Refresh visits'),
                            ),
                          ],
                        ),
                      const SizedBox(height: 26),
                      if (today.isEmpty && !controller.state.readFailed) ...[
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
                      ] else if (today.isNotEmpty) ...[
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text('Visit history', style: type(18)),
                            Text('Newest first', style: type(13, muted)),
                          ],
                        ),
                        gap,
                      ],
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList.builder(
                    itemCount: today.length,
                    itemBuilder: (context, index) {
                      final visit = today[index];
                      return VisitCard(
                        key: ValueKey(visit.id),
                        visit: visit,
                        status: controller.state.sync.statusFor(visit),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
