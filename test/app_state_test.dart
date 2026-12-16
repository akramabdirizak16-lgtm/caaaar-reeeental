import 'package:car_renatl_app/app_state.dart';
import 'package:car_renatl_app/data/rental_repository.dart';
import 'package:car_renatl_app/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late _MemoryRentalRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = _MemoryRentalRepository();
  });

  test('registration and sign-in use the remote-auth repository', () async {
    final state = await AppState.create(repository: repository);
    final registrationError = await state.register(
      name: 'Jordan Lee',
      email: 'Jordan@example.com',
      phone: '5551234567',
      password: 'secure123',
    );

    expect(registrationError, isNull);
    expect(state.currentUser?.name, 'Jordan Lee');

    await state.logout();
    expect(state.currentUser, isNull);
    await state.login(
      email: 'jordan@example.com',
      password: 'secure123',
      rememberMe: false,
    );

    expect(state.currentUser?.email, 'jordan@example.com');
    expect(repository.lastRememberMe, isFalse);
    state.dispose();
  });

  test('a new cloud account receives the bundled sample fleet', () async {
    final state = await AppState.create(repository: repository);
    await state.register(
      name: 'Jordan Lee',
      email: 'jordan@example.com',
      phone: '5551234567',
      password: 'secure123',
    );

    expect(state.cars, hasLength(5));
    expect(
      state.cars.every(
        (car) => car.images.single.startsWith('asset:assets/cars/'),
      ),
      isTrue,
    );
    state.dispose();
  });

  test(
    'overlapping booking is rejected and cancellation releases dates',
    () async {
      final state = await _signedInState(repository);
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

      await state.cancelBooking(state.bookings.first.id);
      expect(state.isCarAvailable(car.id, pickup, returnDate), isTrue);
      state.dispose();
    },
  );

  test('rental periods shorter than one calendar day are rejected', () async {
    final state = await _signedInState(repository);
    final car = state.cars.first;
    final pickup = DateTime.now().add(const Duration(days: 3));

    expect(
      await state.createBooking(
        customerName: 'Taylor Morgan',
        customerEmail: 'taylor@example.com',
        customerPhone: '5550100100',
        carId: car.id,
        pickup: DateTime(pickup.year, pickup.month, pickup.day, 9),
        returnDate: DateTime(pickup.year, pickup.month, pickup.day, 17),
        status: 'Confirmed',
      ),
      'Return date must be after the pickup date.',
    );
    expect(state.bookings, isEmpty);
    state.dispose();
  });
}

Future<AppState> _signedInState(_MemoryRentalRepository repository) async {
  final state = await AppState.create(repository: repository);
  await state.register(
    name: 'Jordan Lee',
    email: 'jordan@example.com',
    phone: '5551234567',
    password: 'secure123',
  );
  return state;
}

class _MemoryRentalRepository implements RentalRepository {
  final Map<String, RentalUser> _usersByEmail = {};
  final Map<String, String> _passwordsByEmail = {};
  final Map<String, List<RentalCar>> _carsByOwner = {};
  final Map<String, List<RentalBooking>> _bookingsByOwner = {};
  final Map<String, List<RentalCustomer>> _customersByOwner = {};
  RentalUser? _session;
  bool? lastRememberMe;
  int _nextId = 0;

  @override
  Future<RentalUser?> restoreSession() async => _session;

  @override
  Future<RentalUser?> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (_usersByEmail.containsKey(email)) {
      throw StateError('An account with this email already exists.');
    }
    final user = RentalUser(
      id: 'user-${_nextId++}',
      name: name,
      email: email,
      phone: phone,
    );
    _usersByEmail[email] = user;
    _passwordsByEmail[email] = password;
    _session = user;
    return user;
  }

  @override
  Future<RentalUser> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final user = _usersByEmail[email];
    if (user == null || _passwordsByEmail[email] != password) {
      throw StateError('Email or password is incorrect.');
    }
    _session = user;
    lastRememberMe = rememberMe;
    return user;
  }

  @override
  Future<void> signOut() async {
    _session = null;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> updatePassword(String password) async {}

  @override
  Future<RentalSnapshot> loadData(String ownerId) async => RentalSnapshot(
    cars: List.of(_carsByOwner[ownerId] ?? const []),
    bookings: List.of(_bookingsByOwner[ownerId] ?? const []),
    customers: List.of(_customersByOwner[ownerId] ?? const []),
  );

  @override
  Future<RentalCar> saveCar(String ownerId, RentalCar car) async {
    final cars = _carsByOwner.putIfAbsent(ownerId, () => []);
    final index = cars.indexWhere((item) => item.id == car.id);
    if (index < 0) {
      cars.add(car);
    } else {
      cars[index] = car;
    }
    return car;
  }

  @override
  Future<void> deleteCar(String ownerId, String carId) async {
    _carsByOwner[ownerId]?.removeWhere((car) => car.id == carId);
  }

  @override
  Future<void> setCarAvailability(
    String ownerId,
    String carId,
    bool isAvailable,
  ) async {
    final cars = _carsByOwner[ownerId]!;
    final index = cars.indexWhere((car) => car.id == carId);
    cars[index] = cars[index].copyWith(isAvailable: isAvailable);
  }

  @override
  Future<void> saveBooking(String ownerId, RentalBooking booking) async {
    await saveBookings(ownerId, [booking]);
  }

  @override
  Future<void> saveBookings(
    String ownerId,
    List<RentalBooking> bookings,
  ) async {
    final saved = _bookingsByOwner.putIfAbsent(ownerId, () => []);
    for (final booking in bookings) {
      final conflict = saved.any(
        (existing) =>
            existing.id != booking.id &&
            existing.carId == booking.carId &&
            existing.status != 'Cancelled' &&
            existing.status != 'Completed' &&
            booking.status != 'Cancelled' &&
            booking.status != 'Completed' &&
            booking.pickupDate.isBefore(existing.returnDate) &&
            booking.returnDate.isAfter(existing.pickupDate),
      );
      if (conflict) throw const BookingConflictException();
    }
    for (final booking in bookings) {
      saved.removeWhere((existing) => existing.id == booking.id);
      saved.add(booking);
    }
  }

  @override
  Future<void> cancelBooking(String ownerId, String bookingId) async {
    final bookings = _bookingsByOwner[ownerId]!;
    final index = bookings.indexWhere((booking) => booking.id == bookingId);
    bookings[index] = bookings[index].copyWith(status: 'Cancelled');
  }

  @override
  Future<void> saveCustomer(String ownerId, RentalCustomer customer) async {
    final customers = _customersByOwner.putIfAbsent(ownerId, () => []);
    final index = customers.indexWhere(
      (item) => item.email == customer.email || item.id == customer.id,
    );
    if (index < 0) {
      customers.add(customer);
    } else {
      customers[index] = customer;
    }
  }
}
