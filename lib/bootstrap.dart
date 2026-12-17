import 'dart:async';
import 'dart:developer';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:spiskalica/core/domain/repository/di.dart' show initDI;
import 'package:spiskalica/generated/codegen_loader.g.dart';

Future<void> bootstrap(FutureOr<Widget> Function() builder) async {
  FlutterError.onError = (details) {
    log(details.exceptionAsString(), stackTrace: details.stack);
  };

  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await EasyLocalization.ensureInitialized();

    initDI();

    runApp(
      EasyLocalization(
        assetLoader: const CodegenLoader(),
        supportedLocales: const [Locale('en'), Locale('sr')],
        path: 'assets/localization',
        fallbackLocale: const Locale('en'),
        child: await builder(),
      ),
    );
  }, (error, stackTrace) => log(error.toString()));
}
