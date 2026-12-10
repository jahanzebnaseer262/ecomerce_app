import 'package:e_commerce/data/repositries/address/address_repository.dart';
import 'package:e_commerce/features/shop/models/address_model.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The signed-in user's delivery addresses.
class AddressController extends GetxController {
  /// Created on first use and kept until logout.
  static AddressController get instance => Get.isRegistered<AddressController>()
      ? Get.find()
      : Get.put(AddressController(), permanent: true);

  final repository = AddressRepository();
  final isLoading = false.obs;
  final isSaving = false.obs;
  final addresses = <AddressModel>[].obs;

  // "Add new address" form
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final phoneNumber = TextEditingController();
  final street = TextEditingController();
  final postalCode = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final country = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    fetchAddresses();
  }

  /// The address orders are delivered to.
  AddressModel? get selectedAddress => addresses.firstWhereOrNull((a) => a.isSelected);

  Future<void> fetchAddresses() async {
    try {
      isLoading.value = true;
      addresses.assignAll(await repository.getAddresses());
    } catch (e) {
      _showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// Save the form as a new address. The first address is selected
  /// automatically. Returns true when saved.
  Future<bool> addNewAddress() async {
    if (isSaving.value) return false;
    if (!(formKey.currentState?.validate() ?? false)) return false;
    if (!await NetworkManager.instance.isConnected()) return false;

    try {
      isSaving.value = true;
      final saved = await repository.addAddress(AddressModel(
        name: name.text.trim(),
        phoneNumber: phoneNumber.text.trim().replaceAll(RegExp(r'[\s-]'), ''),
        street: street.text.trim(),
        postalCode: postalCode.text.trim(),
        city: city.text.trim(),
        state: state.text.trim(),
        country: country.text.trim(),
        isSelected: addresses.isEmpty,
      ));
      addresses.add(saved);
      _clearForm();
      TLoaders.successSnackBar(title: 'Address saved', message: 'Your address has been added.');
      return true;
    } catch (e) {
      _showError(e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> selectAddress(AddressModel address) async {
    if (address.isSelected) return;
    final before = addresses.toList();
    addresses.assignAll(addresses.map((a) => AddressModel.fromJson({
          ...a.toJson(),
          'id': a.id,
          'isSelected': a.id == address.id,
        })));
    try {
      await repository.selectAddress(address.id);
    } catch (e) {
      addresses.assignAll(before);
      _showError(e);
    }
  }

  Future<void> deleteAddress(AddressModel address) async {
    try {
      await repository.deleteAddress(address.id);
      addresses.removeWhere((a) => a.id == address.id);
      // Keep one address selected when the selected one is deleted
      if (address.isSelected && addresses.isNotEmpty) {
        await selectAddress(addresses.first);
      }
      TLoaders.customToast(message: 'Address deleted');
    } catch (e) {
      _showError(e);
    }
  }

  void _clearForm() {
    for (final c in [name, phoneNumber, street, postalCode, city, state, country]) {
      c.clear();
    }
  }

  void _showError(Object e) => TLoaders.errorSnackBar(
      title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));

  @override
  void onClose() {
    for (final c in [name, phoneNumber, street, postalCode, city, state, country]) {
      c.dispose();
    }
    super.onClose();
  }
}
