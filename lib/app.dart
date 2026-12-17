import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:spiskalica/core/domain/repository/di.dart' show container;
import 'package:spiskalica/core/domain/repository/theme_repository.dart';
import 'package:spiskalica/core/presentation/navigation/router_configuration.dart';

class App extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = container.resolve<ThemeRepository>().buildTheme();
    // Dates and amounts follow the app's language. Plain "sr" formats months in Cyrillic, but the app is in Latin.
    Intl.defaultLocale = context.locale.languageCode == 'sr' ? 'sr_Latn' : context.locale.toLanguageTag();
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: MaterialApp.router(
        theme: theme,
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        routerConfig: container.resolve<RouterConfiguration>().router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
