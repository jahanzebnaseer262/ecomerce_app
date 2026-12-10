import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/utils/validators/validation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../utils/constants/size.dart';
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
            child: Column(
              children: [
                TextFormField(
                  controller: controller.name,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => TValidator.validateRequiredText('Name', v),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Iconsax.user),
                    labelText: 'Name'
                  ),

                ),
             const   SizedBox(height: TSizes.spaceBtwInputFields,),
                TextFormField(
                  controller: controller.phoneNumber,
                  keyboardType: TextInputType.phone,
                  validator: TValidator.validateAddressPhone,
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Iconsax.mobile),
                      labelText: 'Phone Number'
                  ),

                ),
                const   SizedBox(height: TSizes.spaceBtwInputFields,),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: controller.street,
                        validator: (v) => TValidator.validateRequiredText('Street', v, max: 200),
                        decoration: const InputDecoration(
                            prefixIcon: Icon(Iconsax.building_31),
                            labelText: 'Street'
                        ),),
                    ),
                  const  SizedBox(width: TSizes.spaceBtwInputFields,),
                    Expanded(
                      child: TextFormField(
                        controller: controller.postalCode,
                        keyboardType: TextInputType.number,
                        validator: (v) => TValidator.validateOptionalText('Postal code', v, max: 20),
                        decoration: const InputDecoration(
                            prefixIcon: Icon(Iconsax.code),
                            labelText: 'Postal Code'
                        ),),
                    ),
                  ],
                ),
                const  SizedBox(height: TSizes.spaceBtwInputFields,),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: controller.city,
                        textCapitalization: TextCapitalization.words,
                        validator: (v) => TValidator.validateRequiredText('City', v),
                        decoration: const InputDecoration(
                            prefixIcon: Icon(Iconsax.building),
                            labelText: 'City'
                        ),),
                    ),
                    const  SizedBox(width: TSizes.spaceBtwInputFields,),
                    Expanded(
                      child: TextFormField(
                        controller: controller.state,
                        textCapitalization: TextCapitalization.words,
                        validator: (v) => TValidator.validateOptionalText('State', v),
                        decoration: const InputDecoration(
                            prefixIcon: Icon(Iconsax.activity),
                            labelText: 'State'
                        ),),
                    ),
                  ],
                ),
                const  SizedBox(height: TSizes.spaceBtwInputFields,),
                TextFormField(
                  controller: controller.country,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => TValidator.validateRequiredText('Country', v),
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Iconsax.global),
                      labelText: 'Country'
                  ),),
             const   SizedBox(height: TSizes.defaultSpace,),
                SizedBox(width: double.infinity,
                child: Obx(
                  () => ElevatedButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : () async {
                              // Navigator (not Get.back) so the "Address saved"
                              // message stays and this screen closes
                              if (await controller.addNewAddress() && context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                      child: Text(controller.isSaving.value ? 'Saving...' : 'Save')),
                ),
                )
              ],
            )),

        ),
      ),
    );
  }
}
