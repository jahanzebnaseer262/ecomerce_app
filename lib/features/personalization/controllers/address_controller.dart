import 'package:e_commerce/data/repositries/address/address_repository.dart';
import 'package:e_commerce/features/personalization/screens/address/widgets/add_new_address.dart';
import 'package:e_commerce/features/shop/models/address_model.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:e_commerce/utils/validators/validation.dart';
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

  /// The database allows at most this many saved addresses per customer.
  static const int maxAddresses = 5;

  /// Country chosen by default in the form.
  static const String defaultCountryCode = 'PK';

  /// "Add address" buttons: open the form, unless the limit is reached.
  void openAddAddress() {
    if (addresses.length >= maxAddresses) {
      TLoaders.warningSnackBar(
          title: 'Address limit reached',
          message: 'You can save up to $maxAddresses addresses. Please delete one first.');
      return;
    }
    Get.to(() => const AddNewAddress());
    loadCountries();
  }

  // ---------------------------------------------------------------- form
  final formKey = GlobalKey<FormState>();
  final countryText = TextEditingController();
  final stateText = TextEditingController();
  final cityText = TextEditingController();
  final street = TextEditingController();
  final postalCode = TextEditingController();
  final name = TextEditingController();
  final phoneNumber = TextEditingController();

  final countries = <GeoCountry>[].obs;
  final states = <GeoState>[].obs;
  final isLoadingLists = false.obs;
  final selectedCountry = Rxn<GeoCountry>();
  final selectedState = Rxn<GeoState>();
  final selectedCity = Rxn<GeoCity>();

  String? get countryCode => selectedCountry.value?.iso2;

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

  /// Load the country list once, and choose Pakistan by default.
  Future<void> loadCountries() async {
    if (countries.isNotEmpty) return;
    try {
      isLoadingLists.value = true;
      countries.assignAll(await repository.getCountries());
      final initial = countries.firstWhereOrNull((c) => c.iso2 == defaultCountryCode);
      if (initial != null && selectedCountry.value == null) await chooseCountry(initial);
    } catch (e) {
      _showError(e);
    } finally {
      isLoadingLists.value = false;
    }
  }

  /// A country was chosen: load its states and reset state and city.
  Future<void> chooseCountry(GeoCountry country) async {
    if (selectedCountry.value?.id == country.id) return;
    selectedCountry.value = country;
    countryText.text = country.name;
    _resetState();
    if (!country.hasPostalCodes) postalCode.clear();
    try {
      isLoadingLists.value = true;
      states.assignAll(await repository.getStates(country.id));
    } catch (e) {
      _showError(e);
    } finally {
      isLoadingLists.value = false;
    }
  }

  /// A state was chosen: reset the city.
  void chooseState(GeoState state) {
    if (selectedState.value?.id == state.id) return;
    selectedState.value = state;
    stateText.text = state.name;
    _resetCity();
  }

  void chooseCity(GeoCity city) {
    selectedCity.value = city;
    cityText.text = city.name;
  }

  /// The text of a list field was edited by hand: forget the old choice.
  void onCountryTyped(String text) {
    if (selectedCountry.value != null && text != selectedCountry.value!.name) {
      selectedCountry.value = null;
      states.clear();
      _resetState();
    }
  }

  void onStateTyped(String text) {
    if (selectedState.value != null && text != selectedState.value!.name) {
      selectedState.value = null;
      _resetCity();
    }
  }

  void onCityTyped(String text) {
    if (selectedCity.value != null && text != selectedCity.value!.name) selectedCity.value = null;
  }

  /// Cities of the chosen state matching what was typed.
  Future<List<GeoCity>> searchCities(String text) async {
    final state = selectedState.value;
    if (state == null) return const [];
    try {
      return await repository.searchCities(state.id, text);
    } catch (e) {
      _showError(e);
      return const [];
    }
  }

  /// Save the form as a new address (checked again on the server). The first
  /// address is selected automatically. Returns true when saved.
  Future<bool> addNewAddress() async {
    if (isSaving.value) return false;
    if (!(formKey.currentState?.validate() ?? false)) return false;
    final city = selectedCity.value;
    if (city == null) return false;
    if (!await NetworkManager.instance.isConnected()) return false;

    try {
      isSaving.value = true;
      final saved = await repository.saveAddress(
        cityId: city.id,
        street: street.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        postalCode: postalCode.text.trim().toUpperCase(),
        name: name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        phone: TValidator.normalizePhone(phoneNumber.text, countryCode: countryCode),
      );
      addresses.add(saved);
      _clearForm();
      TLoaders.successSnackBar(title: 'Address saved', message: 'Your address has been checked and added.');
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
    // Build the new list first: assignAll empties the list before reading
    // the new items, so mapping over the list itself would leave it empty.
    final updated = before
        .map((a) => AddressModel.fromJson({
              ...a.toJson(),
              'id': a.id,
              'country_code': a.countryCode,
              'verified': a.verified,
              'isSelected': a.id == address.id,
            }))
        .toList();
    addresses.assignAll(updated);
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

  void _resetState() {
    selectedState.value = null;
    stateText.clear();
    _resetCity();
  }

  void _resetCity() {
    selectedCity.value = null;
    cityText.clear();
  }

  void _clearForm() {
    for (final c in [street, postalCode, name, phoneNumber]) {
      c.clear();
    }
    // Keep the country (most customers add addresses in the same country)
    _resetState();
  }

  void _showError(Object e) => TLoaders.errorSnackBar(
      title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));

  @override
  void onClose() {
    for (final c in [countryText, stateText, cityText, street, postalCode, name, phoneNumber]) {
      c.dispose();
    }
    super.onClose();
  }
}
