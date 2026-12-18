import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/rental_repository.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  AppState._({required this._repository, required this._preferences});

  final RentalRepository _repository;
  final SharedPreferences _preferences;
  final List<CartRental> _cart = [];
  final List<String> _activities = [];

  List<RentalCustomer> _customers = [];
  List<RentalCar> _cars = [];
  List<RentalBooking> _bookings = [];
  RentalUser? currentUser;
  bool isDarkMode = false;
  bool _authenticationInProgress = false;

  List<RentalCustomer> get customers => List.unmodifiable(_customers);
  List<RentalCar> get cars => List.unmodifiable(_cars);
  List<RentalBooking> get bookings => List.unmodifiable(_bookings);
  List<CartRental> get cart => List.unmodifiable(_cart);
  List<String> get activities => List.unmodifiable(_activities);

  static Future<AppState> create({required RentalRepository repository}) async {
    final preferences = await SharedPreferences.getInstance();
    final state = AppState._(repository: repository, preferences: preferences);
    state.isDarkMode = preferences.getBool('darkMode') ?? false;
    final user = await repository.restoreSession();
    if (user != null) await state._activateUser(user);
    return state;
  }

  Future<void> _activateUser(
    RentalUser user, {
    bool seedSampleCars = false,
  }) async {
    late final RentalSnapshot snapshot;
    if (seedSampleCars) {
      final cars = await Future.wait(
        _sampleCars().map((car) => _repository.saveCar(user.id, car)),
      );
      cars.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      snapshot = RentalSnapshot(
        cars: cars,
        bookings: const [],
        customers: const [],
      );
    } else {
      snapshot = await _repository.loadData(user.id);
    }
    currentUser = user;
    _cars = snapshot.cars;
    _bookings = snapshot.bookings;
    _customers = snapshot.customers;
    _activities
      ..clear()
      ..addAll(
        _preferences.getStringList('activities_${user.id}') ?? const <String>[],
      );
  }

  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (_authenticationInProgress) {
      throw StateError('An authentication request is already in progress.');
    }
    _authenticationInProgress = true;
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final user = await _repository.signUp(
        name: name.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
        password: password,
      );
      await _activateUser(user, seedSampleCars: true);
      _log('New account created');
      notifyListeners();
      return null;
    } finally {
      _authenticationInProgress = false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (_authenticationInProgress) {
      throw StateError('An authentication request is already in progress.');
    }
    _authenticationInProgress = true;
    try {
      final user = await _repository.signIn(
        email: email.trim().toLowerCase(),
        password: password,
        rememberMe: rememberMe,
      );
      await _activateUser(user);
      _log('Signed in');
      notifyListeners();
      return true;
    } finally {
      _authenticationInProgress = false;
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  Future<void> logout() async {
    await _repository.signOut();
    currentUser = null;
    _cars = [];
    _bookings = [];
    _customers = [];
    _cart.clear();
    _activities.clear();
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    isDarkMode = !isDarkMode;
    await _preferences.setBool('darkMode', isDarkMode);
    notifyListeners();
  }

  Future<void> saveCar(RentalCar car) async {
    final ownerId = _requireUser().id;
    final savedCar = await _repository.saveCar(ownerId, car);
    final index = _cars.indexWhere((existing) => existing.id == savedCar.id);
    if (index < 0) {
      _cars = [..._cars, savedCar];
      _log('Added ${savedCar.name} to the fleet');
    } else {
      _cars[index] = savedCar;
      _log('Updated ${savedCar.name}');
    }
    notifyListeners();
  }

  Future<void> deleteCar(String id) async {
    if (_bookings.any(
      (booking) =>
          booking.carId == id &&
          (booking.status == 'Pending' || booking.status == 'Confirmed'),
    )) {
      throw StateError(
        'This car has bookings. Cancel or complete them before deleting it.',
      );
    }
    final car = carById(id);
    await _repository.deleteCar(_requireUser().id, id);
    _cars = _cars.where((item) => item.id != id).toList();
    _cart.removeWhere((item) => item.carId == id);
    if (car != null) _log('Removed ${car.name} from the fleet');
    notifyListeners();
  }

  Future<void> setCarAvailability(String id, bool isAvailable) async {
    final index = _cars.indexWhere((car) => car.id == id);
    if (index < 0) return;
    await _repository.setCarAvailability(_requireUser().id, id, isAvailable);
    _cars[index] = _cars[index].copyWith(isAvailable: isAvailable);
    _log(
      '${_cars[index].name} marked ${isAvailable ? 'available' : 'unavailable'}',
    );
    notifyListeners();
  }

  Future<void> saveCustomer({
    required String name,
    required String email,
    required String phone,
  }) async {
    await _upsertCustomer(name: name, email: email, phone: phone);
    _log('Customer record saved');
    notifyListeners();
  }

  RentalCar? carById(String id) {
    for (final car in _cars) {
      if (car.id == id) return car;
    }
    return null;
  }

  bool isCarAvailable(
    String carId,
    DateTime pickup,
    DateTime returnDate, {
    String? excludingBookingId,
  }) {
    final pickupDay = _dateOnly(pickup);
    final returnDay = _dateOnly(returnDate);
    final car = carById(carId);
    if (car == null || !car.isAvailable || !returnDay.isAfter(pickupDay)) {
      return false;
    }
    return !_bookings.any((booking) {
      if (booking.carId != carId ||
          booking.id == excludingBookingId ||
          booking.status == 'Cancelled' ||
          booking.status == 'Completed') {
        return false;
      }
      return pickupDay.isBefore(booking.returnDate) &&
          returnDay.isAfter(booking.pickupDate);
    });
  }

  void addToCart(String carId) {
    if (_cart.any((item) => item.carId == carId)) return;
    final pickup = _dateOnly(DateTime.now().add(const Duration(days: 1)));
    _cart.add(
      CartRental(
        carId: carId,
        pickupDate: pickup,
        returnDate: pickup.add(const Duration(days: 3)),
      ),
    );
    _log('Added ${carById(carId)?.name ?? 'car'} to the cart');
    notifyListeners();
  }

  void removeFromCart(String carId) {
    _cart.removeWhere((item) => item.carId == carId);
    notifyListeners();
  }

  void updateCartDates(
    String carId, {
    required DateTime pickup,
    required DateTime returnDate,
  }) {
    final index = _cart.indexWhere((item) => item.carId == carId);
    if (index < 0) return;
    _cart[index] = CartRental(
      carId: carId,
      pickupDate: _dateOnly(pickup),
      returnDate: _dateOnly(returnDate),
    );
    notifyListeners();
  }

  double cartTotalFor(CartRental item) =>
      (carById(item.carId)?.pricePerDay ?? 0) * item.rentalDays;

  Future<String?> createBooking({
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String carId,
    required DateTime pickup,
    required DateTime returnDate,
    required String status,
    String? bookingId,
  }) async {
    final pickupDay = _dateOnly(pickup);
    final returnDay = _dateOnly(returnDate);
    if (!returnDay.isAfter(pickupDay)) {
      return 'Return date must be after the pickup date.';
    }
    final car = carById(carId);
    if (car == null) return 'This car is no longer in the fleet.';
    if (status != 'Cancelled' &&
        !isCarAvailable(
          carId,
          pickupDay,
          returnDay,
          excludingBookingId: bookingId,
        )) {
      return 'This car is unavailable for the selected dates.';
    }
    RentalBooking? previous;
    if (bookingId != null) {
      for (final item in _bookings) {
        if (item.id == bookingId) {
          previous = item;
          break;
        }
      }
    }
    final booking = RentalBooking(
      id: bookingId ?? _newId('BK'),
      customerName: customerName.trim(),
      customerEmail: customerEmail.trim().toLowerCase(),
      customerPhone: customerPhone.trim(),
      carId: carId,
      pickupDate: pickupDay,
      returnDate: returnDay,
      totalPrice: car.pricePerDay * returnDay.difference(pickupDay).inDays,
      status: status,
      createdAt: previous?.createdAt ?? DateTime.now(),
    );
    await _upsertCustomer(
      name: booking.customerName,
      email: booking.customerEmail,
      phone: booking.customerPhone,
    );
    try {
      await _repository.saveBooking(_requireUser().id, booking);
    } on BookingConflictException {
      return 'This car is unavailable for the selected dates.';
    }
    if (previous == null) {
      _bookings = [booking, ..._bookings];
      _log('Booking ${booking.id} created for ${car.name}');
    } else {
      _bookings = _bookings
          .map((item) => item.id == booking.id ? booking : item)
          .toList();
      _log('Booking ${booking.id} updated');
    }
    notifyListeners();
    return null;
  }

  Future<void> cancelBooking(String id) async {
    final index = _bookings.indexWhere((booking) => booking.id == id);
    if (index < 0) return;
    await _repository.cancelBooking(_requireUser().id, id);
    _bookings[index] = _bookings[index].copyWith(status: 'Cancelled');
    _log('Booking $id cancelled');
    notifyListeners();
  }

  Future<void> checkoutCart() async {
    final user = _requireUser();
    final items = List<CartRental>.from(_cart);
    for (final item in items) {
      if (item.rentalDays < 1 ||
          !isCarAvailable(item.carId, item.pickupDate, item.returnDate)) {
        throw StateError(
          'A car in your cart is no longer available for the selected dates.',
        );
      }
    }
    final newBookings = <RentalBooking>[];
    for (final item in items) {
      final car = carById(item.carId);
      if (car == null) {
        throw StateError('A car in your cart is no longer in the fleet.');
      }
      newBookings.add(
        RentalBooking(
          id: _newId('BK'),
          customerName: user.name,
          customerEmail: user.email,
          customerPhone: user.phone,
          carId: car.id,
          pickupDate: item.pickupDate,
          returnDate: item.returnDate,
          totalPrice: cartTotalFor(item),
          status: 'Confirmed',
          createdAt: DateTime.now(),
        ),
      );
    }
    await _upsertCustomer(
      name: user.name,
      email: user.email,
      phone: user.phone,
    );
    try {
      await _repository.saveBookings(user.id, newBookings);
    } on BookingConflictException {
      throw StateError(
        'A car in your cart is no longer available for the selected dates.',
      );
    }
    _bookings = [...newBookings, ..._bookings];
    for (final booking in newBookings) {
      _log(
        'Booking ${booking.id} created for ${carById(booking.carId)?.name ?? 'car'}',
      );
    }
    _cart.clear();
    notifyListeners();
  }

  RentalUser _requireUser() {
    final user = currentUser;
    if (user == null) throw StateError('Sign in before changing rental data.');
    return user;
  }

  Future<void> _upsertCustomer({
    required String name,
    required String email,
    required String phone,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final index = _customers.indexWhere(
      (customer) => customer.email == normalizedEmail,
    );
    final customer = RentalCustomer(
      id: index < 0 ? _newId('CUS') : _customers[index].id,
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
    );
    await _repository.saveCustomer(_requireUser().id, customer);
    if (index < 0) {
      _customers = [..._customers, customer];
    } else {
      _customers[index] = customer;
    }
  }

  void _log(String message) {
    final now = DateTime.now();
    final entry =
        '$message · ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _activities.insert(0, entry);
    if (_activities.length > 12) _activities.removeLast();
    unawaited(
      _preferences.setStringList(
        'activities_${currentUser?.id ?? 'guest'}',
        _activities,
      ),
    );
  }

  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0xFFFFFFFF)}';

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static List<RentalCar> _sampleCars() => const [
    RentalCar(
      id: 'car-aurora',
      name: 'Civic',
      brand: 'Honda',
      model: 'Civic EX',
      year: 2024,
      registrationNumber: 'CR-2401',
      pricePerDay: 62,
      description:
          'A refined, efficient sedan for city trips and weekend escapes.',
      fuelType: 'Hybrid',
      transmission: 'Automatic',
      seats: 5,
      color: 'Pearl white',
      images: ['asset:assets/cars/honda-civic.jpg'],
      isAvailable: true,
    ),
    RentalCar(
      id: 'car-venture',
      name: 'Model Y',
      brand: 'Tesla',
      model: 'Model Y Long Range',
      year: 2025,
      registrationNumber: 'CR-2508',
      pricePerDay: 118,
      description:
          'All-electric comfort, generous cargo space, and effortless range.',
      fuelType: 'Electric',
      transmission: 'Automatic',
      seats: 5,
      color: 'Midnight silver',
      images: ['asset:assets/cars/tesla-model-y.jpg'],
      isAvailable: true,
    ),
    RentalCar(
      id: 'car-summit',
      name: 'RAV4',
      brand: 'Toyota',
      model: 'RAV4 Adventure',
      year: 2023,
      registrationNumber: 'CR-2315',
      pricePerDay: 89,
      description:
          'A versatile SUV with room for family, friends, and luggage.',
      fuelType: 'Hybrid',
      transmission: 'Automatic',
      seats: 5,
      color: 'Forest green',
      images: ['asset:assets/cars/toyota-rav4.jpg'],
      isAvailable: true,
    ),
    RentalCar(
      id: 'car-city',
      name: 'Mini Cooper',
      brand: 'MINI',
      model: 'Cooper S',
      year: 2024,
      registrationNumber: 'CR-2419',
      pricePerDay: 74,
      description: 'A spirited compact with a premium feel and easy parking.',
      fuelType: 'Petrol',
      transmission: 'Automatic',
      seats: 4,
      color: 'British racing green',
      images: ['asset:assets/cars/mini-cooper.jpg'],
      isAvailable: true,
    ),
    RentalCar(
      id: 'car-grand',
      name: 'Explorer',
      brand: 'Ford',
      model: 'Explorer XLT',
      year: 2022,
      registrationNumber: 'CR-2227',
      pricePerDay: 96,
      description:
          'Three-row space and confident capability for longer journeys.',
      fuelType: 'Petrol',
      transmission: 'Automatic',
      seats: 7,
      color: 'Carbonized gray',
      images: ['asset:assets/cars/ford-explorer.jpg'],
      isAvailable: false,
    ),
  ];
}
