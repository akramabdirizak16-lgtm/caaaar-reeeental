import 'dart:math';

import 'package:hive_ce/hive.dart';

import '../models.dart';
import 'password_security.dart';
import 'rental_repository.dart';

class LocalRentalRepository implements RentalRepository {
  LocalRentalRepository._({
    required this._accounts,
    required this._sessions,
    required this._cars,
    required this._bookings,
    required this._customers,
  });

  static const _accountsBoxName = 'northstar_accounts';
  static const _sessionsBoxName = 'northstar_sessions';
  static const _carsBoxName = 'northstar_cars';
  static const _bookingsBoxName = 'northstar_bookings';
  static const _customersBoxName = 'northstar_customers';
  static const _rememberedEmailKey = 'rememberedEmail';

  final Box<dynamic> _accounts;
  final Box<dynamic> _sessions;
  final Box<dynamic> _cars;
  final Box<dynamic> _bookings;
  final Box<dynamic> _customers;
  String? _activeEmail;

  static Future<LocalRentalRepository> open() async {
    final boxes = await Future.wait([
      Hive.openBox<dynamic>(_accountsBoxName),
      Hive.openBox<dynamic>(_sessionsBoxName),
      Hive.openBox<dynamic>(_carsBoxName),
      Hive.openBox<dynamic>(_bookingsBoxName),
      Hive.openBox<dynamic>(_customersBoxName),
    ]);
    return LocalRentalRepository._(
      accounts: boxes[0],
      sessions: boxes[1],
      cars: boxes[2],
      bookings: boxes[3],
      customers: boxes[4],
    );
  }

  @override
  Future<RentalUser?> restoreSession() async {
    final email = _sessions.get(_rememberedEmailKey) as String?;
    if (email == null) return null;
    final account = _accounts.get(email);
    if (account == null) {
      await _sessions.delete(_rememberedEmailKey);
      return null;
    }
    _activeEmail = email;
    return _userFromAccount(_asMap(account));
  }

  @override
  Future<RentalUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    if (name.trim().length < 2) {
      throw StateError('Enter your full name.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw StateError('Enter a valid email address.');
    }
    if (phone.trim().length < 7) {
      throw StateError('Enter a valid phone number.');
    }
    if (_accounts.containsKey(normalizedEmail)) {
      throw StateError('An account with this email already exists.');
    }
    final passwordError = LocalPasswordSecurity.validate(password);
    if (passwordError != null) throw StateError(passwordError);

    final user = RentalUser(
      id: _newId('user'),
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
    );
    final passwordHash = await LocalPasswordSecurity.hash(password);
    await _accounts.put(normalizedEmail, {
      ...user.toJson(),
      'passwordHash': passwordHash,
    });
    await _sessions.put(_rememberedEmailKey, normalizedEmail);
    _activeEmail = normalizedEmail;
    return user;
  }

  @override
  Future<RentalUser> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final accountValue = _accounts.get(normalizedEmail);
    if (accountValue == null) {
      throw StateError('Email or password is incorrect.');
    }
    final account = _asMap(accountValue);
    final passwordHash = account['passwordHash'] as String?;
    if (passwordHash == null ||
        !await LocalPasswordSecurity.verify(password, passwordHash)) {
      throw StateError('Email or password is incorrect.');
    }

    if (rememberMe) {
      await _sessions.put(_rememberedEmailKey, normalizedEmail);
    } else {
      await _sessions.delete(_rememberedEmailKey);
    }
    _activeEmail = normalizedEmail;
    return _userFromAccount(account);
  }

  @override
  Future<void> signOut() async {
    _activeEmail = null;
    await _sessions.delete(_rememberedEmailKey);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final email = _activeEmail;
    if (email == null) {
      throw StateError('Sign in before changing your password.');
    }
    final passwordError = LocalPasswordSecurity.validate(newPassword);
    if (passwordError != null) throw StateError(passwordError);

    final account = _asMap(_accounts.get(email));
    final passwordHash = account['passwordHash'] as String?;
    if (passwordHash == null ||
        !await LocalPasswordSecurity.verify(currentPassword, passwordHash)) {
      throw StateError('Current password is incorrect.');
    }
    account['passwordHash'] = await LocalPasswordSecurity.hash(newPassword);
    await _accounts.put(email, account);
  }

  @override
  Future<RentalSnapshot> loadData(String ownerId) async {
    _requireAccount(ownerId);
    final cars = _readRecords(
      _cars,
      ownerId,
      (data) => RentalCar.fromJson(data),
    )..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final bookings = _readRecords(
      _bookings,
      ownerId,
      (data) => RentalBooking.fromJson(data),
    )..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final customers = _readRecords(
      _customers,
      ownerId,
      (data) => RentalCustomer.fromJson(data),
    )..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return RentalSnapshot(cars: cars, bookings: bookings, customers: customers);
  }

  @override
  Future<RentalCar> saveCar(String ownerId, RentalCar car) async {
    _requireAccount(ownerId);
    final registration = car.registrationNumber.trim().toLowerCase();
    final duplicate =
        _readRecords(_cars, ownerId, (data) => RentalCar.fromJson(data)).any(
          (existing) =>
              existing.id != car.id &&
              existing.registrationNumber.trim().toLowerCase() == registration,
        );
    if (duplicate) {
      throw StateError('A car with this registration number already exists.');
    }
    await _putRecord(_cars, ownerId, car.id, car.toJson());
    return car;
  }

  @override
  Future<void> deleteCar(String ownerId, String carId) async {
    _requireAccount(ownerId);
    final hasActiveBooking =
        _readRecords(
          _bookings,
          ownerId,
          (data) => RentalBooking.fromJson(data),
        ).any(
          (booking) =>
              booking.carId == carId &&
              (booking.status == 'Pending' || booking.status == 'Confirmed'),
        );
    if (hasActiveBooking) {
      throw StateError(
        'This car has bookings. Cancel or complete them before deleting it.',
      );
    }
    await _cars.delete(_recordKey(ownerId, carId));
  }

  @override
  Future<void> setCarAvailability(
    String ownerId,
    String carId,
    bool isAvailable,
  ) async {
    _requireAccount(ownerId);
    final record = _readRecord(_cars, ownerId, carId);
    if (record == null) throw StateError('This car is no longer in the fleet.');
    final car = RentalCar.fromJson(record);
    await _putRecord(
      _cars,
      ownerId,
      carId,
      car.copyWith(isAvailable: isAvailable).toJson(),
    );
  }

  @override
  Future<void> saveBooking(String ownerId, RentalBooking booking) =>
      saveBookings(ownerId, [booking]);

  @override
  Future<void> saveBookings(
    String ownerId,
    List<RentalBooking> bookings,
  ) async {
    _requireAccount(ownerId);
    final existing = _readRecords(
      _bookings,
      ownerId,
      (data) => RentalBooking.fromJson(data),
    );
    for (var index = 0; index < bookings.length; index++) {
      final candidate = bookings[index];
      if (!candidate.returnDate.isAfter(candidate.pickupDate)) {
        throw StateError('Return date must be after the pickup date.');
      }
      if (_readRecord(_cars, ownerId, candidate.carId) == null) {
        throw StateError('This car is no longer in the fleet.');
      }
      final previousCandidates = bookings.take(index);
      final conflicts = [...existing, ...previousCandidates].any(
        (other) =>
            other.id != candidate.id &&
            other.carId == candidate.carId &&
            _isActiveBooking(other.status) &&
            _isActiveBooking(candidate.status) &&
            candidate.pickupDate.isBefore(other.returnDate) &&
            candidate.returnDate.isAfter(other.pickupDate),
      );
      if (conflicts) throw const BookingConflictException();
    }

    for (final booking in bookings) {
      await _putRecord(_bookings, ownerId, booking.id, booking.toJson());
    }
  }

  @override
  Future<void> cancelBooking(String ownerId, String bookingId) async {
    _requireAccount(ownerId);
    final record = _readRecord(_bookings, ownerId, bookingId);
    if (record == null) return;
    final booking = RentalBooking.fromJson(record);
    await _putRecord(
      _bookings,
      ownerId,
      bookingId,
      booking.copyWith(status: 'Cancelled').toJson(),
    );
  }

  @override
  Future<void> saveCustomer(String ownerId, RentalCustomer customer) async {
    _requireAccount(ownerId);
    final normalizedEmail = _normalizeEmail(customer.email);
    final duplicate =
        _readRecords(
          _customers,
          ownerId,
          (data) => RentalCustomer.fromJson(data),
        ).any(
          (existing) =>
              existing.id != customer.id &&
              _normalizeEmail(existing.email) == normalizedEmail,
        );
    if (duplicate) {
      throw StateError('A customer with this email already exists.');
    }
    await _putRecord(_customers, ownerId, customer.id, customer.toJson());
  }

  void _requireAccount(String ownerId) {
    final email = _activeEmail;
    if (email == null) {
      throw StateError('Sign in before changing rental data.');
    }
    final account = _accounts.get(email);
    if (account == null || _asMap(account)['id'] != ownerId) {
      throw StateError('You are not signed in to this rental account.');
    }
  }

  List<T> _readRecords<T>(
    Box<dynamic> box,
    String ownerId,
    T Function(Map<String, dynamic>) decode,
  ) {
    final prefix = '$ownerId::';
    return box.keys
        .whereType<String>()
        .where((key) => key.startsWith(prefix))
        .map((key) => _asMap(box.get(key)))
        .map((record) => decode(_asMap(record['data'])))
        .toList();
  }

  Map<String, dynamic>? _readRecord(
    Box<dynamic> box,
    String ownerId,
    String id,
  ) {
    final record = box.get(_recordKey(ownerId, id));
    return record == null ? null : _asMap(_asMap(record)['data']);
  }

  Future<void> _putRecord(
    Box<dynamic> box,
    String ownerId,
    String id,
    Map<String, dynamic> data,
  ) => box.put(_recordKey(ownerId, id), {'ownerId': ownerId, 'data': data});

  static String _recordKey(String ownerId, String id) => '$ownerId::$id';

  static RentalUser _userFromAccount(Map<String, dynamic> account) =>
      RentalUser.fromJson(account);

  static Map<String, dynamic> _asMap(dynamic value) =>
      Map<String, dynamic>.from(value as Map);

  static bool _isActiveBooking(String status) =>
      status == 'Pending' || status == 'Confirmed';

  static String _normalizeEmail(String email) => email.trim().toLowerCase();

  static String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0xFFFFFFFF)}';
}
