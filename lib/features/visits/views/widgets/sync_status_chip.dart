import 'package:flutter/material.dart';

import '../../models/sync_status.dart';

class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip(this.status, {super.key});
  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color, background) = switch (status) {
      SyncStatus.pending => (
        'Pending',
        Icons.schedule_rounded,
        const Color(0xFF874700),
        const Color(0xFFFFF1D6),
      ),
      SyncStatus.synced => (
        'Synced',
        Icons.cloud_done_outlined,
        const Color(0xFF126541),
        const Color(0xFFDEF6E9),
      ),
      SyncStatus.failed => (
        'Failed',
        Icons.error_outline_rounded,
        const Color(0xFFA31C21),
        const Color(0xFFFFE6E6),
      ),
    };
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: background,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
