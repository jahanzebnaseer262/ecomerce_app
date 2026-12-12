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

  /// ISO country code, e.g. 'PK' (decides Cash on Delivery and shipping).
  final String countryCode;

  /// True when the address was checked by the server when it was saved.
  /// Older addresses are not, and cannot be used for new orders.
  final bool verified;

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
    this.countryCode = '',
    this.verified = true,
  });

  /// Addresses in Pakistan (Cash on Delivery, domestic shipping).
  bool get isDomestic => countryCode.toUpperCase() == 'PK';

  /// Street, city, state, postal code and country on one line.
  String get fullAddress => [street, city, state, postalCode, country]
      .where((part) => part.trim().isNotEmpty)
      .join(', ');

  /// The address as saved inside an order.
  Map<String, dynamic> toJson() => {
        'name': name,
        'phoneNumber': phoneNumber,
        'street': street,
        'postalCode': postalCode,
        'city': city,
        'state': state,
        'country': country,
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
        countryCode: (json['country_code'] ?? '').toString().trim(),
        verified: json['verified'] ?? true,
      );
}

/// A country from the geo_countries table.
class GeoCountry {
  final int id;
  final String name;
  final String iso2;
  final String? postalRegex; // null: the country has no postal codes
  final String? postalExample;

  const GeoCountry({required this.id, required this.name, required this.iso2, this.postalRegex, this.postalExample});

  bool get hasPostalCodes => postalRegex != null && postalRegex!.isNotEmpty;

  factory GeoCountry.fromJson(Map<String, dynamic> json) => GeoCountry(
        id: json['id'] as int,
        name: json['name'] ?? '',
        iso2: (json['iso2'] ?? '').toString().trim(),
        postalRegex: json['postal_regex'],
        postalExample: json['postal_example'],
      );

  @override
  String toString() => name;
}

/// A state or province from the geo_states table.
class GeoState {
  final int id;
  final String name;
  final String? postalPrefix; // e.g. California '9[0-5]|96[01]'

  const GeoState({required this.id, required this.name, this.postalPrefix});

  factory GeoState.fromJson(Map<String, dynamic> json) =>
      GeoState(id: json['id'] as int, name: json['name'] ?? '', postalPrefix: json['postal_prefix']);

  @override
  String toString() => name;
}

/// A city or town from the geo_cities table.
class GeoCity {
  final int id;
  final String name;
  final List<String> postalPrefixes; // Pakistan: e.g. Lahore ['53', '54', '55']

  const GeoCity({required this.id, required this.name, this.postalPrefixes = const []});

  factory GeoCity.fromJson(Map<String, dynamic> json) => GeoCity(
        id: json['id'] as int,
        name: json['name'] ?? '',
        postalPrefixes: (json['postal_prefixes'] ?? '').toString().split('|').where((e) => e.isNotEmpty).toList(),
      );

  @override
  String toString() => name;
}
