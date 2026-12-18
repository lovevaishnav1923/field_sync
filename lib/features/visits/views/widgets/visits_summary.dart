import 'package:flutter/material.dart';

import '../../../../app/app_theme.dart';
import '../../../../core/services/connectivity_service.dart';
import '../../viewmodels/visits_view_model.dart';

class VisitsSummary extends StatelessWidget {
  const VisitsSummary({super.key, required this.vm});
  final VisitsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final older = vm.outstanding - vm.unsyncedToday;
    final offline = vm.network == NetworkState.offline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF064F48),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _Metric('Total visits', vm.visits.length)),
                  Container(height: 46, width: 1, color: Colors.white24),
                  const SizedBox(width: 20),
                  Expanded(child: _Metric('Unsynced', vm.unsyncedToday)),
                ],
              ),
              if (older > 0) ...[
                const SizedBox(height: 12),
                Text(
                  '$older unsynced from other days',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
              if (vm.isSyncing || (!offline && vm.outstanding > 0)) ...[
                const SizedBox(height: 14),
                if (vm.isSyncing)
                  const LinearProgressIndicator(color: Color(0xFF8BEBCA))
                else
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFCBF7E6),
                      foregroundColor: ink,
                    ),
                    onPressed: vm.canSync ? vm.retry : null,
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Sync now'),
                  ),
              ],
            ],
          ),
        ),
        if (offline)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Visits are saved on this device and will sync when you’re back online.',
              style: TextStyle(color: muted),
            ),
          ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.count);
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: Color(0xFFC7E7E1))),
      Text(
        '$count',
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ],
  );
}
