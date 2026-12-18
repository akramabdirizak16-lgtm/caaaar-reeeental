import '../models.dart';

class RentalSnapshot {
  const RentalSnapshot({
    required this.cars,
    required this.bookings,
    required this.customers,
  });

  final List<RentalCar> cars;
  final List<RentalBooking> bookings;
  final List<RentalCustomer> customers;
}

class BookingConflictException implements Exception {
  const BookingConflictException();
}

abstract interface class RentalRepository {
  Future<RentalUser?> restoreSession();

  Future<RentalUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  Future<RentalUser> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  });

  Future<void> signOut();

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<RentalSnapshot> loadData(String ownerId);

  Future<RentalCar> saveCar(String ownerId, RentalCar car);

  Future<void> deleteCar(String ownerId, String carId);

  Future<void> setCarAvailability(
    String ownerId,
    String carId,
    bool isAvailable,
  );

  Future<void> saveBooking(String ownerId, RentalBooking booking);

  Future<void> saveBookings(String ownerId, List<RentalBooking> bookings);

  Future<void> cancelBooking(String ownerId, String bookingId);

  Future<void> saveCustomer(String ownerId, RentalCustomer customer);
}
