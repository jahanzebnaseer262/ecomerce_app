import 'dart:async';

import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/shop/models/address_model.dart';
import 'package:e_commerce/utils/validators/validation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../utils/constants/size.dart';

/// Delivery address form. Country, state/province and city are chosen from
/// lists of real places; the street and postal code are typed and checked
/// (also on the server, which saves the address).
class AddNewAddress extends StatelessWidget {
  const AddNewAddress({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AddressController.instance;
    return Scaffold(
      appBar: const TAppBar(
        showBackArrow: true,
        title: Text('Add new Address'),
      ),
      body: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Form(
            key: controller.formKey,
            // Each field checks itself once it is changed (see below); the
            // whole form is checked when Save is pressed. A form-wide setting
            // would also count the automatic "Pakistan" as typing and show
            // every error as soon as the form opens.
            child: Obx(() {
              final country = controller.selectedCountry.value;
              final state = controller.selectedState.value;
              final listsLoading = controller.isLoadingLists.value;
              return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (listsLoading) const LinearProgressIndicator(minHeight: 2),
                if (listsLoading) const SizedBox(height: TSizes.spaceBtwInputFields),

                //Country
                _ListField<GeoCountry>(
                  textController: controller.countryText,
                  label: 'Country',
                  icon: Iconsax.global,
                  options: (query) => _filter(controller.countries, query),
                  onSelected: controller.chooseCountry,
                  onTyped: controller.onCountryTyped,
                  validator: (_) => controller.selectedCountry.value == null ? 'Choose your country from the list' : null,
                ),
                const SizedBox(height: TSizes.spaceBtwInputFields,),

                //State / Province
                _ListField<GeoState>(
                  key: ValueKey('state-${country?.id}'),
                  textController: controller.stateText,
                  label: TValidator.isPakistanCode(country?.iso2) ? 'Province' : 'State / Province',
                  icon: Iconsax.map,
                  enabled: country != null,
                  options: (query) => _filter(controller.states, query),
                  onSelected: controller.chooseState,
                  onTyped: controller.onStateTyped,
                  validator: (_) => controller.selectedState.value == null ? 'Choose your state or province from the list' : null,
                ),
                const SizedBox(height: TSizes.spaceBtwInputFields,),

                //City
                _ListField<GeoCity>(
                  key: ValueKey('city-${state?.id}'),
                  textController: controller.cityText,
                  label: 'City',
                  icon: Iconsax.building,
                  enabled: state != null,
                  options: controller.searchCities,
                  searchDelay: const Duration(milliseconds: 250),
                  onSelected: controller.chooseCity,
                  onTyped: controller.onCityTyped,
                  validator: (_) => controller.selectedCity.value == null ? 'Choose your city from the list' : null,
                ),
                const SizedBox(height: TSizes.spaceBtwInputFields,),

                //Street (typed)
                TextFormField(
                  controller: controller.street,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r"[\p{L}\p{N} ,.#/\-'()]", unicode: true)),
                    LengthLimitingTextInputFormatter(200),
                  ],
                  validator: TValidator.validateStreet,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Iconsax.building_31),
                    labelText: 'Street Address',
                    hintText: 'House 12, Street 4, Block B',
                  ),
                ),

                //Postal code (only in countries that use them)
                if (country?.hasPostalCodes ?? true) ...[
                  const SizedBox(height: TSizes.spaceBtwInputFields,),
                  TextFormField(
                    controller: controller.postalCode,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    textCapitalization: TextCapitalization.characters,
                    keyboardType: TValidator.isPakistanCode(country?.iso2) ? TextInputType.number : TextInputType.text,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 \-]')),
                      LengthLimitingTextInputFormatter(12),
                    ],
                    validator: (v) => TValidator.validatePostalCode(v,
                        country: controller.selectedCountry.value,
                        state: controller.selectedState.value,
                        city: controller.selectedCity.value),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Iconsax.code),
                      labelText: 'Postal Code',
                      hintText: country?.postalExample,
                    ),
                  ),
                ],
                const SizedBox(height: TSizes.spaceBtwInputFields,),

                //Who receives the order
                TextFormField(
                  controller: controller.name,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r"[\p{L} .'\-]", unicode: true)),
                    LengthLimitingTextInputFormatter(60),
                  ],
                  validator: TValidator.validatePersonName,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Iconsax.user),
                    labelText: 'Full Name',
                    hintText: 'First and last name',
                  ),
                ),
                const SizedBox(height: TSizes.spaceBtwInputFields,),
                TextFormField(
                  controller: controller.phoneNumber,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s()]')),
                    LengthLimitingTextInputFormatter(20),
                  ],
                  validator: (v) => TValidator.validateAddressPhone(v, countryCode: controller.countryCode),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Iconsax.mobile),
                    labelText: 'Mobile Number',
                    hintText: TValidator.isPakistanCode(country?.iso2) ? '0300 1234567' : 'With country code, e.g. +44 7400 123456',
                  ),
                ),
                const SizedBox(height: TSizes.defaultSpace,),
                ElevatedButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : () async {
                              // Navigator (not Get.back) so the "Address saved"
                              // message stays and this screen closes
                              if (await controller.addNewAddress() && context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                      child: Text(controller.isSaving.value ? 'Checking address...' : 'Save')),
              ],
            );
            })),
        ),
      ),
    );
  }

  /// Items whose name starts with (then contains) the query.
  static List<T> _filter<T>(List<T> items, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return items;
    final starts = items.where((i) => i.toString().toLowerCase().startsWith(q));
    final contains = items.where((i) {
      final name = i.toString().toLowerCase();
      return !name.startsWith(q) && name.contains(q);
    });
    return [...starts, ...contains];
  }
}

/// A text field that shows a filtered list of choices (country, state, city).
/// Only a value picked from the list counts as chosen.
class _ListField<T extends Object> extends StatefulWidget {
  const _ListField({
    super.key,
    required this.textController,
    required this.label,
    required this.icon,
    required this.options,
    required this.onSelected,
    required this.onTyped,
    required this.validator,
    this.enabled = true,
    this.searchDelay,
  });

  final TextEditingController textController;
  final String label;
  final IconData icon;
  final FutureOr<List<T>> Function(String query) options;
  final ValueChanged<T> onSelected;
  final ValueChanged<String> onTyped;
  final FormFieldValidator<String> validator;
  final bool enabled;
  final Duration? searchDelay; // wait until typing pauses (server searches)

  @override
  State<_ListField<T>> createState() => _ListFieldState<T>();
}

class _ListFieldState<T extends Object> extends State<_ListField<T>> {
  final _focusNode = FocusNode();
  int _request = 0;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<Iterable<T>> _options(TextEditingValue value) async {
    final request = ++_request;
    if (widget.searchDelay != null) {
      await Future.delayed(widget.searchDelay!);
      if (request != _request) return const [];
    }
    final result = await widget.options(value.text);
    // Hide the list when the text already is the chosen item
    if (result.length == 1 && result.first.toString().toLowerCase() == value.text.trim().toLowerCase()) {
      return const [];
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<T>(
        textEditingController: widget.textController,
        focusNode: _focusNode,
        optionsBuilder: _options,
        displayStringForOption: (o) => o.toString(),
        onSelected: (o) {
          widget.onSelected(o);
          _focusNode.unfocus();
        },
        fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) => TextFormField(
          controller: textController,
          focusNode: focusNode,
          enabled: widget.enabled,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          textCapitalization: TextCapitalization.words,
          validator: widget.validator,
          onChanged: widget.onTyped,
          decoration: InputDecoration(
            prefixIcon: Icon(widget.icon),
            labelText: widget.label,
            hintText: 'Type to search',
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: 280, maxWidth: constraints.maxWidth),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  return ListTile(
                    dense: true,
                    title: Text(option.toString()),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
