import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/app/bootstrap.dart';
import 'package:studyflow_ai/core/database/hive_database.dart';
import 'package:studyflow_ai/firebase_options.dart';

/// Starts StudyFlow AI inside Riverpod's dependency container.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await HiveDatabase.initialize();
  runApp(const ProviderScope(child: StudyFlowBootstrap()));
}
