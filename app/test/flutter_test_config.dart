import 'dart:async';

import 'package:dreamjob/core/di/injection_container.dart';

/// Registers the dependency graph once, like main() does, so widgets that
/// are not given a provider by the test still resolve one from the locator.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  initDependencies();
  await testMain();
}
