import 'dart:io';

import 'package:car_renatl_app/app_state.dart';
import 'package:car_renatl_app/data/local_rental_repository.dart';
import 'package:car_renatl_app/data/password_security.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _authenticationTestTimeout = Timeout(Duration(minutes: 2));

void main() {
  late Directory databaseDirectory;
  late LocalRentalRepository repository;

  setUpAll(() async {
    databaseDirectory = await Directory.systemTemp.createTemp(
      'northstar-hive-tests-',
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

  test('password verification accepts existing PBKDF2 hashes', () async {
    const storedHash =
        'pbkdf2-sha256:600000:AAECAwQFBgcICQoLDA0ODw==:'
        'I0KnGcqP9H2zum-bCNwXkUSG4J_qsooJEQ4RnSyiGyA=';

    expect(await LocalPasswordSecurity.verify('Secure123', storedHash), isTrue);
    expect(
      await LocalPasswordSecurity.verify('Incorrect123', storedHash),
      isFalse,
    );
  }, timeout: _authenticationTestTimeout);

  test('registration hashes passwords and restores a local session', () async {
    final state = await AppState.create(repository: repository);
    await _register(state);

    expect(state.currentUser?.email, 'jordan@example.com');
    expect(state.cars, hasLength(5));

    final account = Hive.box<dynamic>(
      'northstar_accounts',
    ).get('jordan@example.com') as Map;
    expect(account['passwordHash'], startsWith('pbkdf2-sha256:600000:'));
    expect(account.values, isNot(contains('Secure123')));

    state.dispose();
    await Hive.close();
    repository = await LocalRentalRepository.open();
    expect((await repository.restoreSession())?.email, 'jordan@example.com');
  }, timeout: _authenticationTestTimeout);

  test('password policy and password changes are enforced locally', () async {
    final state = await AppState.create(repository: repository);
    await _register(state);

    expect(LocalPasswordSecurity.validate('short'), isNotNull);
    expect(LocalPasswordSecurity.validate('allletters'), isNotNull);
    expect(LocalPasswordSecurity.validate('Secure123'), isNull);

    await expectLater(
      state.changePassword(
        currentPassword: 'Incorrect123',
        newPassword: 'NewPassword123',
      ),
      throwsA(isA<StateError>()),
    );
    await state.changePassword(
      currentPassword: 'Secure123',
      newPassword: 'NewPassword123',
    );
    await state.logout();
    await state.login(
      email: 'jordan@example.com',
      password: 'NewPassword123',
      rememberMe: false,
    );
    expect(state.currentUser?.email, 'jordan@example.com');

    state.dispose();
  }, timeout: _authenticationTestTimeout);

  test('remember me controls whether a session survives restart', () async {
    final state = await AppState.create(repository: repository);
    await _register(state);
    await state.logout();
    await state.login(
      email: 'jordan@example.com',
      password: 'Secure123',
      rememberMe: false,
    );
    state.dispose();

    await Hive.close();
    repository = await LocalRentalRepository.open();
    expect(await repository.restoreSession(), isNull);

    await repository.signIn(
      email: 'jordan@example.com',
      password: 'Secure123',
      rememberMe: true,
    );
    await Hive.close();
    repository = await LocalRentalRepository.open();
    expect((await repository.restoreSession())?.email, 'jordan@example.com');
  }, timeout: _authenticationTestTimeout);

  test('fleet CRUD and customer data persist in the local database', () async {
    final state = await AppState.create(repository: repository);
    await _register(state);

    final original = state.cars.first;
    final edited = original.copyWith(name: 'Updated Civic');
    await state.saveCar(edited);
    expect(state.carById(original.id)?.name, 'Updated Civic');

    final added = original.copyWith(
      id: 'local-car-test',
      name: 'Local test car',
      registrationNumber: 'LOCAL-TEST-1',
    );
    await state.saveCar(added);
    expect(state.carById(added.id), isNotNull);

    await state.saveCustomer(
      name: 'Taylor Morgan',
      email: 'taylor@example.com',
      phone: '5550100100',
    );
    await state.deleteCar(added.id);
    expect(state.carById(added.id), isNull);

    final snapshot = await repository.loadData(state.currentUser!.id);
    expect(
      snapshot.cars.singleWhere((car) => car.id == original.id).name,
      'Updated Civic',
    );
    expect(snapshot.cars, hasLength(5));
    expect(snapshot.customers.single.email, 'taylor@example.com');

    for (final car in state.cars.toList()) {
      await state.deleteCar(car.id);
    }
    await state.logout();
    await state.login(
      email: 'jordan@example.com',
      password: 'Secure123',
      rememberMe: false,
    );
    expect(state.cars, isEmpty);
    state.dispose();
  }, timeout: _authenticationTestTimeout);

  test(
    'booking conflicts, cancellation, and checkout use local storage',
    () async {
      final state = await AppState.create(repository: repository);
      await _register(state);
      final car = state.cars.first;
      final pickup = DateTime.now().add(const Duration(days: 10));
      final returnDate = pickup.add(const Duration(days: 4));

      expect(
        await state.createBooking(
          customerName: 'Taylor Morgan',
          customerEmail: 'taylor@example.com',
          customerPhone: '5550100100',
          carId: car.id,
          pickup: pickup,
          returnDate: returnDate,
          status: 'Confirmed',
        ),
        isNull,
      );
      expect(
        await state.createBooking(
          customerName: 'Alex Morgan',
          customerEmail: 'alex@example.com',
          customerPhone: '5550100101',
          carId: car.id,
          pickup: pickup.add(const Duration(days: 1)),
          returnDate: returnDate.add(const Duration(days: 1)),
          status: 'Confirmed',
        ),
        'This car is unavailable for the selected dates.',
      );

      final bookingId = state.bookings.first.id;
      await state.cancelBooking(bookingId);
      expect(state.isCarAvailable(car.id, pickup, returnDate), isTrue);
      final snapshot = await repository.loadData(state.currentUser!.id);
      expect(snapshot.bookings.single.status, 'Cancelled');

      state.addToCart(car.id);
      await state.checkoutCart();
      expect(state.bookings, hasLength(2));
      expect(state.cart, isEmpty);
      state.dispose();
    },
    timeout: _authenticationTestTimeout,
  );

  test('registration rejects duplicate accounts and weak passwords', () async {
    final state = await AppState.create(repository: repository);
    await _register(state);
    await state.logout();

    await expectLater(
      state.register(
        name: 'Another User',
        email: 'JORDAN@example.com',
        phone: '5550100101',
        password: 'Secure123',
      ),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      state.register(
        name: 'Another User',
        email: 'another@example.com',
        phone: '5550100101',
        password: 'allletters',
      ),
      throwsA(isA<StateError>()),
    );
    state.dispose();
  }, timeout: _authenticationTestTimeout);

  test('overlapping authentication requests are rejected', () async {
    final state = await AppState.create(repository: repository);
    final registration = state.register(
      name: 'Jordan Lee',
      email: 'Jordan@example.com',
      phone: '5551234567',
      password: 'Secure123',
    );

    await expectLater(
      state.login(
        email: 'Jordan@example.com',
        password: 'Secure123',
        rememberMe: true,
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'An authentication request is already in progress.',
        ),
      ),
    );
    expect(await registration, isNull);
    state.dispose();
  }, timeout: _authenticationTestTimeout);
}

Future<void> _register(AppState state) async {
  final error = await state.register(
    name: 'Jordan Lee',
    email: 'Jordan@example.com',
    phone: '5551234567',
    password: 'Secure123',
  );
  expect(error, isNull);
}
