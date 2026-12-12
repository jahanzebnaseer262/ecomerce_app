import 'package:e_commerce/features/shop/models/address_model.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and saves the signed-in user's delivery addresses.
class AddressRepository extends GetxController {
  static AddressRepository get instance => Get.find();

  final supaBase = Supabase.instance.client;

  Future<List<AddressModel>> getAddresses() async {
    try {
      final rows = await supaBase.from('addresses').select().order('created_at');
      return rows.map(AddressModel.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load your addresses. Please try again.');
    }
  }

  /// All countries, A-Z.
  Future<List<GeoCountry>> getCountries() async {
    try {
      final rows = await supaBase
          .from('geo_countries')
          .select('id, name, iso2, postal_regex, postal_example')
          .order('name');
      return rows.map(GeoCountry.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load the list of countries. Please try again.');
    }
  }

  /// The states/provinces of a country, A-Z.
  Future<List<GeoState>> getStates(int countryId) async {
    try {
      final rows = await supaBase
          .from('geo_states')
          .select('id, name, postal_prefix')
          .eq('country_id', countryId)
          .order('name');
      return rows.map(GeoState.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load the states. Please try again.');
    }
  }

  /// Cities of a state whose name starts with [query] (all if empty), A-Z.
  Future<List<GeoCity>> searchCities(int stateId, String query) async {
    try {
      final rows = await supaBase
          .from('geo_cities')
          .select('id, name, postal_prefixes')
          .eq('state_id', stateId)
          .like('search_name', '${_fold(query)}%')
          .order('name')
          .limit(60);
      return rows.map(GeoCity.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load the cities. Please try again.');
    }
  }

  /// Save a new address. The server checks every field and fills in the
  /// state and country from the chosen city.
  Future<AddressModel> saveAddress({
    required int cityId,
    required String street,
    required String postalCode,
    required String name,
    required String phone,
  }) async {
    final data = await _call({
      'action': 'save',
      'cityId': cityId,
      'street': street,
      'postalCode': postalCode,
      'name': name,
      'phone': phone,
    });
    return AddressModel.fromJson(Map<String, dynamic>.from(data['address'] as Map));
  }

  /// Lower case, as stored in geo_cities.search_name (accents are removed
  /// there, so "muzaffarabad" finds "Muzaffarābād"). % and _ are escaped.
  static String _fold(String text) =>
      text.trim().toLowerCase().replaceAll(r'\', '').replaceAll('%', r'\%').replaceAll('_', r'\_');

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    try {
      final response = await supaBase.functions.invoke('addresses', body: body);
      return Map<String, dynamic>.from(response.data as Map);
    } on FunctionException catch (e) {
      // The server's messages are written for customers
      final details = e.details;
      if (details is Map && details['error'] is String) throw Exception(details['error']);
      throw Exception('Could not save the address right now. Please try again in a moment.');
    } catch (e) {
      throw Exception('Could not reach the server. Please check your connection.');
    }
  }

  ///Make this the selected address (the others are unselected)
  Future<void> selectAddress(String addressId) async {
    try {
      await supaBase.rpc('select_address', params: {'p_address_id': addressId});
    } catch (e) {
      throw Exception('Could not select the address. Please try again.');
    }
  }

  Future<void> deleteAddress(String addressId) async {
    try {
      await supaBase.from('addresses').delete().eq('id', addressId);
    } catch (e) {
      throw Exception('Could not delete the address. Please try again.');
    }
  }
}
