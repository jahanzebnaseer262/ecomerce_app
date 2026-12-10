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

  ///Save a new address and return it with its id
  Future<AddressModel> addAddress(AddressModel address) async {
    try {
      final row = await supaBase.from('addresses').insert(address.toJson()).select().single();
      return AddressModel.fromJson(row);
    } catch (e) {
      throw Exception('Could not save the address. Please check the details and try again.');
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
