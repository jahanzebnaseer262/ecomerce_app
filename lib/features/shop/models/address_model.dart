/// A delivery address from the 'addresses' table
/// (also used for the copy saved inside an order).
class AddressModel {
  final String id;
  final String name;
  final String phoneNumber;
  final String street;
  final String postalCode;
  final String city;
  final String state;
  final String country;
  final bool isSelected;

  const AddressModel({
    this.id = '',
    required this.name,
    required this.phoneNumber,
    required this.street,
    this.postalCode = '',
    required this.city,
    this.state = '',
    required this.country,
    this.isSelected = false,
  });

  /// Street, city, state, postal code and country on one line.
  String get fullAddress => [street, city, state, postalCode, country]
      .where((part) => part.trim().isNotEmpty)
      .join(', ');

  /// Fields the app is allowed to save (the id and owner are set by the server).
  Map<String, dynamic> toJson() => {
        'name': name,
        'phoneNumber': phoneNumber,
        'street': street,
        'postalCode': postalCode,
        'city': city,
        'state': state,
        'country': country,
        'isSelected': isSelected,
      };

  factory AddressModel.fromJson(Map<String, dynamic> json) => AddressModel(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        phoneNumber: json['phoneNumber'] ?? '',
        street: json['street'] ?? '',
        postalCode: json['postalCode'] ?? '',
        city: json['city'] ?? '',
        state: json['state'] ?? '',
        country: json['country'] ?? '',
        isSelected: json['isSelected'] ?? false,
      );
}
