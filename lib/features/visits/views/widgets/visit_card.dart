import 'package:flutter/material.dart';

import '../../../../app/app_theme.dart';
import '../../models/sync_status.dart';
import '../../models/visit.dart';
import '../../models/visit_outcome.dart';
import 'sync_status_chip.dart';

class VisitCard extends StatelessWidget {
  const VisitCard({super.key, required this.visit});
  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(visit.createdAt.toLocal())
        .format(context);
    final icon = switch (visit.outcome) {
      VisitOutcome.interested => Icons.thumb_up_outlined,
      VisitOutcome.notInterested => Icons.thumb_down_outlined,
      VisitOutcome.followUpRequired => Icons.event_repeat_rounded,
      VisitOutcome.saleCompleted => Icons.shopping_bag_outlined,
    };
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  visit.shopName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SyncStatusChip(visit.syncStatus),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(icon, size: 17, color: teal),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  visit.outcome.label,
                  style: const TextStyle(
                    color: teal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(visit.note, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 12),
          Text(time, style: const TextStyle(color: muted, fontSize: 13)),
          if (visit.syncStatus == SyncStatus.failed) ...[
            const SizedBox(height: 8),
            Text(
              visit.nextRetryAt == null
                  ? '${visit.lastError ?? 'Sync failed.'} Saved on this device.'
                  : 'Saved locally. Waiting to retry.',
              style: const TextStyle(color: muted),
            ),
          ],
        ],
      ),
    );
  }
}
