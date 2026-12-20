import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/visit.dart';
import '../style.dart';

class VisitCard extends StatelessWidget {
  const VisitCard({
    super.key,
    required this.visit,
    required this.sendingId,
    required this.failed,
  });
  final Visit visit;
  final int? sendingId;
  final bool failed;
  @override
  Widget build(BuildContext context) {
    final sent = visit.synced, sending = sendingId == visit.id;
    final color = sent ? green : const Color(0xff915100);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe6df)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined, color: green),
              const SizedBox(width: 9),
              Expanded(child: Text(visit.details.shop, style: type(17))),
              Text(
                DateFormat('h:mm a').format(visit.loggedAt),
                style: type(12, muted),
              ),
            ],
          ),
          if (visit.details.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                visit.details.note,
                style: type(15, muted, FontWeight.w400),
              ),
            ),
          gap,
          Row(
            children: [
              Expanded(
                child: Text(visit.details.outcome.label, style: type(14)),
              ),
              Icon(
                sent
                    ? Icons.cloud_done_outlined
                    : sending
                    ? Icons.sync
                    : Icons.schedule,
                color: color,
                size: 17,
              ),
              const SizedBox(width: 5),
              Text(
                sent
                    ? 'Synced'
                    : sending
                    ? 'Syncing'
                    : failed
                    ? 'Retry pending'
                    : 'Pending',
                style: type(13, color),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
