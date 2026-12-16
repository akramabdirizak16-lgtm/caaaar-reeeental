import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import '../supabase_config.dart';
import 'rental_repository.dart';

class SupabaseRentalRepository implements RentalRepository {
  SupabaseRentalRepository(this._client, this._sessionStorage);

  final SupabaseClient _client;
  final RentalSessionStorage _sessionStorage;

  @override
  Future<RentalUser?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _loadProfile(user);
  }

  @override
  Future<RentalUser?> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': name, 'phone': phone},
    );
    final user = response.user;
    if (user == null || response.session == null) return null;
    return _loadProfile(user);
  }

  @override
  Future<RentalUser> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    await _sessionStorage.setRememberSession(rememberMe);
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('The sign-in response did not include a user.');
    }
    return _loadProfile(user);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> sendPasswordReset(String email) async {
    final redirectUri = Uri.base.replace(
      queryParameters: {...Uri.base.queryParameters, 'recovery': '1'},
    );
    await _client.auth.resetPasswordForEmail(
      email,
      redirectTo: redirectUri.toString(),
    );
  }

  @override
  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<RentalSnapshot> loadData(String ownerId) async {
    final carRows = await _client
        .from('cars')
        .select()
        .eq('owner_id', ownerId)
        .order('name');
    final bookingRows = await _client
        .from('bookings')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);
    final customerRows = await _client
        .from('customers')
        .select()
        .eq('owner_id', ownerId)
        .order('name');
    return RentalSnapshot(
      cars: carRows.map(_carFromRow).toList(),
      bookings: bookingRows.map(_bookingFromRow).toList(),
      customers: customerRows.map(_customerFromRow).toList(),
    );
  }

  @override
  Future<RentalCar> saveCar(String ownerId, RentalCar car) async {
    final images = await _persistImages(ownerId, car);
    await _client.from('cars').upsert({
      'id': car.id,
      'owner_id': ownerId,
      'name': car.name,
      'brand': car.brand,
      'model': car.model,
      'year': car.year,
      'registration_number': car.registrationNumber,
      'price_per_day': car.pricePerDay,
      'description': car.description,
      'fuel_type': car.fuelType,
      'transmission': car.transmission,
      'seats': car.seats,
      'color': car.color,
      'images': images,
      'is_available': car.isAvailable,
    }, onConflict: 'id,owner_id');
    return car.copyWith(images: images);
  }

  @override
  Future<void> deleteCar(String ownerId, String carId) async {
    await _client.from('cars').delete().eq('owner_id', ownerId).eq('id', carId);
  }

  @override
  Future<void> setCarAvailability(
    String ownerId,
    String carId,
    bool isAvailable,
  ) async {
    await _client
        .from('cars')
        .update({'is_available': isAvailable})
        .eq('owner_id', ownerId)
        .eq('id', carId);
  }

  @override
  Future<void> saveBooking(String ownerId, RentalBooking booking) async {
    try {
      await _client
          .from('bookings')
          .upsert(_bookingRow(ownerId, booking), onConflict: 'id');
    } on PostgrestException catch (error) {
      if (error.code == '23P01') throw const BookingConflictException();
      rethrow;
    }
  }

  @override
  Future<void> saveBookings(
    String ownerId,
    List<RentalBooking> bookings,
  ) async {
    if (bookings.isEmpty) return;
    try {
      await _client
          .from('bookings')
          .insert(bookings.map((item) => _bookingRow(ownerId, item)).toList());
    } on PostgrestException catch (error) {
      if (error.code == '23P01') throw const BookingConflictException();
      rethrow;
    }
  }

  @override
  Future<void> cancelBooking(String ownerId, String bookingId) async {
    await _client
        .from('bookings')
        .update({'status': 'Cancelled'})
        .eq('owner_id', ownerId)
        .eq('id', bookingId);
  }

  @override
  Future<void> saveCustomer(String ownerId, RentalCustomer customer) async {
    await _client.from('customers').upsert({
      'id': customer.id,
      'owner_id': ownerId,
      'name': customer.name,
      'email': customer.email,
      'phone': customer.phone,
    }, onConflict: 'id,owner_id');
  }

  Future<RentalUser> _loadProfile(User user) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    return RentalUser(
      id: user.id,
      name:
          row?['full_name'] as String? ??
          metadata['full_name'] as String? ??
          '',
      email: row?['email'] as String? ?? user.email ?? '',
      phone: row?['phone'] as String? ?? metadata['phone'] as String? ?? '',
    );
  }

  Future<List<String>> _persistImages(String ownerId, RentalCar car) async {
    final storage = _client.storage.from('car-images');
    final images = <String>[];
    for (final image in car.images) {
      if (image.startsWith('asset:') ||
          image.startsWith('https://') ||
          image.startsWith('http://')) {
        images.add(image);
        continue;
      }
      final bytes = Uint8List.fromList(base64Decode(image));
      final format = _imageFormat(bytes);
      final path =
          '$ownerId/${car.id}/${DateTime.now().microsecondsSinceEpoch}.${format.extension}';
      await storage.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: format.contentType),
      );
      images.add(storage.getPublicUrl(path));
    }
    return images;
  }

  static ({String extension, String contentType}) _imageFormat(
    Uint8List bytes,
  ) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return (extension: 'jpg', contentType: 'image/jpeg');
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47) {
      return (extension: 'png', contentType: 'image/png');
    }
    if (bytes.length >= 6 && String.fromCharCodes(bytes.take(3)) == 'GIF') {
      return (extension: 'gif', contentType: 'image/gif');
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return (extension: 'webp', contentType: 'image/webp');
    }
    throw const FormatException('Unsupported car image format.');
  }

  static RentalCar _carFromRow(Map<String, dynamic> row) => RentalCar(
    id: row['id'] as String,
    name: row['name'] as String,
    brand: row['brand'] as String,
    model: row['model'] as String,
    year: row['year'] as int,
    registrationNumber: row['registration_number'] as String,
    pricePerDay: (row['price_per_day'] as num).toDouble(),
    description: row['description'] as String,
    fuelType: row['fuel_type'] as String,
    transmission: row['transmission'] as String,
    seats: row['seats'] as int,
    color: row['color'] as String,
    images: List<String>.from(row['images'] as List? ?? const <String>[]),
    isAvailable: row['is_available'] as bool,
  );

  static RentalBooking _bookingFromRow(Map<String, dynamic> row) =>
      RentalBooking(
        id: row['id'] as String,
        customerName: row['customer_name'] as String,
        customerEmail: row['customer_email'] as String,
        customerPhone: row['customer_phone'] as String,
        carId: row['car_id'] as String,
        pickupDate: DateTime.parse(row['pickup_date'] as String),
        returnDate: DateTime.parse(row['return_date'] as String),
        totalPrice: (row['total_price'] as num).toDouble(),
        status: row['status'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
      );

  static RentalCustomer _customerFromRow(Map<String, dynamic> row) =>
      RentalCustomer(
        id: row['id'] as String,
        name: row['name'] as String,
        email: row['email'] as String,
        phone: row['phone'] as String,
      );

  static Map<String, dynamic> _bookingRow(
    String ownerId,
    RentalBooking booking,
  ) => {
    'id': booking.id,
    'owner_id': ownerId,
    'customer_name': booking.customerName,
    'customer_email': booking.customerEmail,
    'customer_phone': booking.customerPhone,
    'car_id': booking.carId,
    'pickup_date': _dateOnly(booking.pickupDate),
    'return_date': _dateOnly(booking.returnDate),
    'total_price': booking.totalPrice,
    'status': booking.status,
    'created_at': booking.createdAt.toUtc().toIso8601String(),
  };

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
