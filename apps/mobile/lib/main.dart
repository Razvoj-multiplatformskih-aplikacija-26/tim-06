import 'package:blocs/blocs.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'data/secure_token_store.dart';
import 'dependencies.dart';
import 'server_address.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) Bloc.observer = ConsoleBlocObserver(debugPrint);

  // Za rad bez servera zamenite ovu liniju sa: AppDependencies.fake()
  const useFake = bool.fromEnvironment('FAKE_DATA');
  final dependencies = useFake
      ? AppDependencies.fake()
      : AppDependencies.server(baseUri: serverAddress(), tokens: const SecureTokenStore());

  runApp(StazeApp(dependencies: dependencies));
}
