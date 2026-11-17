import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalenda_mobile/core/providers.dart';
import 'package:kalenda_mobile/core/push/push_service.dart';
import 'package:kalenda_mobile/features/app_gate/data/app_config_repository.dart';
import 'package:kalenda_mobile/features/app_gate/model/app_config.dart';
import 'package:kalenda_mobile/features/app_gate/viewmodel/app_gate_viewmodel.dart';
import 'package:kalenda_mobile/features/app_lock/data/app_lock_repository.dart';
import 'package:kalenda_mobile/main.dart';

import 'support/fake_repositories.dart';
import 'support/fake_services.dart';
import 'support/fakes.dart';

class _FakeRemoteConfig extends RemoteConfigViewModel {
  _FakeRemoteConfig(this.config);

  final RemoteAppConfig config;

  @override
  Future<RemoteAppConfig> build() async => config;
}

Widget _app({String? staffToken, bool lockEnabled = false, RemoteAppConfig config = const RemoteAppConfig(), String installed = '1.0.0'}) {
  return ProviderScope(
    overrides: [
      tokenStoreProvider.overrideWithValue(FakeTokenStore(staff: staffToken)),
      pushServiceProvider.overrideWith(NoPush.new),
      appLockRepositoryProvider.overrideWithValue(FakeAppLockRepository(enabled: lockEnabled, authenticates: false)),
      remoteConfigProvider.overrideWith(() => _FakeRemoteConfig(config)),
      appConfigRepositoryProvider.overrideWithValue(FakeAppConfigRepository(installed)),
    ],
    child: const KalendaApp(),
  );
}

/// A teszt-környezet alapnyelve angol: magyar felülettel indítjuk az appot.
void _hungarian(WidgetTester tester) {
  tester.platformDispatcher.localesTestValue = const [Locale('hu', 'HU')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
}

void main() {
  testWidgets('az app elindul: belépés nélkül a vállalkozói / munkatársi belépő a kezdőképernyő', (tester) async {
    _hungarian(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Időpontfoglalás egyszerűen'), findsOneWidget);
    expect(find.text('Új vállalkozást indítok'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNothing);
  });

  testWidgets('bekapcsolt zárnál belépett fiókkal a zárképernyő takarja az appot', (tester) async {
    _hungarian(tester);
    await tester.pumpWidget(_app(staffToken: 'tok', lockEnabled: true));
    await tester.pumpAndSettle();

    expect(find.text('Az alkalmazás zárolva van'), findsOneWidget);
    expect(find.text('Az azonosítás nem sikerült.'), findsOneWidget); // az automatikus feloldási kísérlet elbukott
  });

  testWidgets('elavult verziónál a kötelező frissítés oldal jelenik meg', (tester) async {
    _hungarian(tester);
    await tester.pumpWidget(
      _app(
        config: const RemoteAppConfig(minVersion: '2.0.0'),
        installed: '1.0.0',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Frissítés szükséges'), findsOneWidget);
  });

  testWidgets('elég friss verziónál nincs kényszer', (tester) async {
    _hungarian(tester);
    await tester.pumpWidget(
      _app(
        config: const RemoteAppConfig(minVersion: '1.0.0'),
        installed: '1.0.0',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Frissítés szükséges'), findsNothing);
    expect(find.text('Új vállalkozást indítok'), findsOneWidget);
  });
}
