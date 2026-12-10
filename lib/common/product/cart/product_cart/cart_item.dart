import 'package:flutter/material.dart';

import '../../../../utils/constants/colors.dart';
import '../../../../utils/constants/size.dart';
import '../../../../utils/helpers/helper_functions.dart';
import '../../../images/round_image.dart';
import '../../../widgets/texts/t_brand_title_text_with_verified_icon.dart';

/// Picture, brand, title and chosen size of one cart or order item.
class TCartItem extends StatelessWidget {
  const TCartItem({
    super.key,
    required this.title,
    required this.image,
    this.brandName,
    this.attributes = const {},
  });

  final String title;
  final String image;
  final String? brandName;

  /// Chosen options, e.g. {'Size': '42'}
  final Map<String, String> attributes;

  @override
  Widget build(BuildContext context) {
    final darkMode= THelperFunctions.isDarkMode(context);
    return Row(
      children: [
        TRoundedImage(
          imageUrl: image,
          isNetworkImage: true,
          height: 60,
          width: 60,
          padding: const  EdgeInsets.all(TSizes.sm),
          backgroundColor: darkMode? TColors.darkerGrey :TColors.white,
        ),
        const    SizedBox(width: TSizes.spaceBtwItems,),
        //Title, brand and size
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (brandName != null && brandName!.isNotEmpty)
                BrandTitleWithVerifiedIcon(title: brandName!),
              Text(title,
                style: Theme.of(context).textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              //Attributes
              if (attributes.isNotEmpty)
              Text.rich(
                  TextSpan(
                      children: [
                        for (final a in attributes.entries) ...[
                          TextSpan(text: '${a.key} ', style: Theme.of(context).textTheme.bodySmall),
                          TextSpan(text: '${a.value} ', style: Theme.of(context).textTheme.bodyLarge),
                        ]
                      ]
                  )
              )
            ],
          ),
        )
      ],
    );
  }
}
