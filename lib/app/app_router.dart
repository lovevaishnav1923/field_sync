import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/visits/viewmodels/add_visit_view_model.dart';
import '../features/visits/viewmodels/visits_view_model.dart';
import '../features/visits/views/add_visit_screen.dart';
import '../features/visits/views/visits_screen.dart';

GoRouter createRouter(GetIt services) => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => ChangeNotifierProvider(
        create: (_) => services<VisitsViewModel>(),
        child: const VisitsScreen(),
      ),
      routes: [
        GoRoute(
          path: 'add-visit',
          builder: (_, _) => ChangeNotifierProvider(
            create: (_) => services<AddVisitViewModel>(),
            child: const AddVisitScreen(),
          ),
        ),
      ],
    ),
  ],
);
