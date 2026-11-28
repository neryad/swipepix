import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/data/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LocalStore store;
  var storageDegraded = false;
  try {
    store = await createProductionLocalStore();
  } catch (_) {
    store = MemoryLocalStore();
    storageDegraded = true;
  }
  runApp(
    ProviderScope(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        storageDegradedProvider.overrideWithValue(storageDegraded),
      ],
      child: const SwipePixApp(),
    ),
  );
}
