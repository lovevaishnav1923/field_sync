import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app.dart';
import 'app/app_theme.dart';
import 'app/dependencies.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});

  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<GetIt> _startup = _open();

  Future<GetIt> _open() async {
    await Hive.initFlutter();
    final box = await Hive.openBox<Map>('visits');
    return configureDependencies(box);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<GetIt>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.hasData) return FieldSyncApp(services: snapshot.requireData);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        home: Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.storage_rounded, size: 36),
                      const SizedBox(height: 16),
                      const Text('Could not open your saved visits.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => setState(() => _startup = _open()),
                        child: const Text('Try again'),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
