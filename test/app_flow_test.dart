import 'dart:io';

import 'package:car_renatl_app/app_screens.dart';
import 'package:car_renatl_app/app_state.dart';
import 'package:car_renatl_app/data/local_rental_repository.dart';
import 'package:car_renatl_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory databaseDirectory;
  late LocalRentalRepository repository;

  setUpAll(() async {
    databaseDirectory = await Directory.systemTemp.createTemp(
      'northstar-flow-tests-',
    );
    Hive.init(databaseDirectory.path);
  });

  setUp(() async {
    await Hive.close();
    if (await databaseDirectory.exists()) {
      await for (final entity in databaseDirectory.list()) {
        await entity.delete(recursive: true);
      }
    }
    SharedPreferences.setMockInitialValues({});
    repository = await LocalRentalRepository.open();
  });

  tearDown(() async {
    await Hive.close();
  });

  tearDownAll(() async {
    await Hive.close();
    await databaseDirectory.delete(recursive: true);
  });

  testWidgets('opens the dashboard, saves local fleet data, and signs in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = await tester.runAsync(
      () => AppState.create(repository: repository),
    );
    if (state == null) throw StateError('Unable to initialize app state.');
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const RentalApp()),
    );
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.text('Create account').last);
    await tester.pump();
    expect(find.text('Create your account'), findsOneWidget);
    final registrationError = await tester.runAsync(
      () => state.register(
        name: 'Jordan Lee',
        email: 'Jordan@example.com',
        phone: '5551234567',
        password: 'Secure123',
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const RentalApp()),
    );
    expect(registrationError, isNull);
    expect(state.currentUser?.email, 'jordan@example.com');
    expect(find.byType(RentalWorkspace), findsOneWidget);
    expect(state.cars, hasLength(5));

    final addedCar = state.cars.first.copyWith(
      id: 'local-ui-test-car',
      name: 'Local Test Car',
      registrationNumber: 'LOCAL-UI-1',
    );
    await tester.runAsync(() => state.saveCar(addedCar));
    expect(
      state.cars.any((car) => car.registrationNumber == 'LOCAL-UI-1'),
      isTrue,
    );

    await tester.runAsync(state.logout);
    await tester.pump();
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.runAsync(
      () => state.login(
        email: 'jordan@example.com',
        password: 'Secure123',
        rememberMe: false,
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const RentalApp()),
    );

    expect(state.currentUser?.email, 'jordan@example.com');
    expect(find.byType(RentalWorkspace), findsOneWidget);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
