class RentalUser {
  const RentalUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
  });

  final String id;
  final String name;
  final String email;
  final String phone;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
  };

  factory RentalUser.fromJson(Map<String, dynamic> json) => RentalUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String,
  );
}

class RentalCustomer {
  const RentalCustomer({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
  });

  final String id;
  final String name;
  final String email;
  final String phone;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
  };

  factory RentalCustomer.fromJson(Map<String, dynamic> json) => RentalCustomer(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String,
  );
}

class RentalCar {
  const RentalCar({
    required this.id,
    required this.name,
    required this.brand,
    required this.model,
    required this.year,
    required this.registrationNumber,
    required this.pricePerDay,
    required this.description,
    required this.fuelType,
    required this.transmission,
    required this.seats,
    required this.color,
    required this.images,
    required this.isAvailable,
  });

  final String id;
  final String name;
  final String brand;
  final String model;
  final int year;
  final String registrationNumber;
  final double pricePerDay;
  final String description;
  final String fuelType;
  final String transmission;
  final int seats;
  final String color;
  final List<String> images;
  final bool isAvailable;

  RentalCar copyWith({
    String? id,
    String? name,
    String? brand,
    String? model,
    int? year,
    String? registrationNumber,
    double? pricePerDay,
    String? description,
    String? fuelType,
    String? transmission,
    int? seats,
    String? color,
    List<String>? images,
    bool? isAvailable,
  }) => RentalCar(
    id: id ?? this.id,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    model: model ?? this.model,
    year: year ?? this.year,
    registrationNumber: registrationNumber ?? this.registrationNumber,
    pricePerDay: pricePerDay ?? this.pricePerDay,
    description: description ?? this.description,
    fuelType: fuelType ?? this.fuelType,
    transmission: transmission ?? this.transmission,
    seats: seats ?? this.seats,
    color: color ?? this.color,
    images: images ?? this.images,
    isAvailable: isAvailable ?? this.isAvailable,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'model': model,
    'year': year,
    'registrationNumber': registrationNumber,
    'pricePerDay': pricePerDay,
    'description': description,
    'fuelType': fuelType,
    'transmission': transmission,
    'seats': seats,
    'color': color,
    'images': images,
    'isAvailable': isAvailable,
  };

  factory RentalCar.fromJson(Map<String, dynamic> json) => RentalCar(
    id: json['id'] as String,
    name: json['name'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    year: json['year'] as int,
    registrationNumber: json['registrationNumber'] as String,
    pricePerDay: (json['pricePerDay'] as num).toDouble(),
    description: json['description'] as String,
    fuelType: json['fuelType'] as String,
    transmission: json['transmission'] as String,
    seats: json['seats'] as int,
    color: json['color'] as String,
    images: List<String>.from(json['images'] as List),
    isAvailable: json['isAvailable'] as bool,
  );
}

class RentalBooking {
  const RentalBooking({
    required this.id,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.carId,
    required this.pickupDate,
    required this.returnDate,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String carId;
  final DateTime pickupDate;
  final DateTime returnDate;
  final double totalPrice;
  final String status;
  final DateTime createdAt;

  int get rentalDays => returnDate.difference(pickupDate).inDays;

  RentalBooking copyWith({
    String? id,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
    String? carId,
    DateTime? pickupDate,
    DateTime? returnDate,
    double? totalPrice,
    String? status,
    DateTime? createdAt,
  }) => RentalBooking(
    id: id ?? this.id,
    customerName: customerName ?? this.customerName,
    customerEmail: customerEmail ?? this.customerEmail,
    customerPhone: customerPhone ?? this.customerPhone,
    carId: carId ?? this.carId,
    pickupDate: pickupDate ?? this.pickupDate,
    returnDate: returnDate ?? this.returnDate,
    totalPrice: totalPrice ?? this.totalPrice,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'customerName': customerName,
    'customerEmail': customerEmail,
    'customerPhone': customerPhone,
    'carId': carId,
    'pickupDate': pickupDate.toIso8601String(),
    'returnDate': returnDate.toIso8601String(),
    'totalPrice': totalPrice,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
  };

  factory RentalBooking.fromJson(Map<String, dynamic> json) => RentalBooking(
    id: json['id'] as String,
    customerName: json['customerName'] as String,
    customerEmail: json['customerEmail'] as String,
    customerPhone: json['customerPhone'] as String,
    carId: json['carId'] as String,
    pickupDate: DateTime.parse(json['pickupDate'] as String),
    returnDate: DateTime.parse(json['returnDate'] as String),
    totalPrice: (json['totalPrice'] as num).toDouble(),
    status: json['status'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class CartRental {
  const CartRental({
    required this.carId,
    required this.pickupDate,
    required this.returnDate,
  });

  final String carId;
  final DateTime pickupDate;
  final DateTime returnDate;

  int get rentalDays => returnDate.difference(pickupDate).inDays;

  CartRental copyWith({DateTime? pickupDate, DateTime? returnDate}) =>
      CartRental(
        carId: carId,
        pickupDate: pickupDate ?? this.pickupDate,
        returnDate: returnDate ?? this.returnDate,
      );
}
