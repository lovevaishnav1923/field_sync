import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_theme.dart';
import '../../../core/services/connectivity_service.dart';
import '../viewmodels/visits_view_model.dart';
import 'widgets/visit_card.dart';
import 'widgets/visits_summary.dart';

class VisitsScreen extends StatelessWidget {
  const VisitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VisitsViewModel>();
    final date = MaterialLocalizations.of(context).formatMediumDate(vm.today);
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.storefront_rounded, color: teal, size: 27),
            SizedBox(width: 9),
            Flexible(
              child: FittedBox(fit: BoxFit.scaleDown, child: Text('FieldSync')),
            ),
          ],
        ),
        actions: [_NetworkIndicator(vm.network), const SizedBox(width: 18)],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(date, style: const TextStyle(color: muted)),
                        const SizedBox(height: 4),
                        const Text(
                          "Today's visits",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 30,
                            letterSpacing: -0.9,
                          ),
                        ),
                        const SizedBox(height: 18),
                        VisitsSummary(vm: vm),
                        if (vm.storageError)
                          const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text(
                              'Could not save a sync update. Check device storage and retry.',
                              style: TextStyle(color: Color(0xFFA31C21)),
                            ),
                          ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (vm.visits.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(24, 24, 24, 108),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 32,
                              backgroundColor: Color(0xFFDFF1EC),
                              child: Icon(
                                Icons.storefront_outlined,
                                size: 32,
                                color: teal,
                              ),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No visits yet',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Tap Add visit to record your first stop.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 100),
                    sliver: SliverList.separated(
                      itemCount: vm.visits.length,
                      itemBuilder: (_, index) =>
                          VisitCard(visit: vm.visits[index]),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-visit'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add visit'),
      ),
    );
  }
}

class _NetworkIndicator extends StatelessWidget {
  const _NetworkIndicator(this.network);
  final NetworkState network;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (network) {
      NetworkState.online => ('Online', teal),
      NetworkState.offline => ('Offline', const Color(0xFF995204)),
      NetworkState.checking => ('Checking', muted),
      NetworkState.unknown => ('Unknown', muted),
    };
    return Row(
      children: [
        Icon(Icons.circle, color: color, size: 9),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
