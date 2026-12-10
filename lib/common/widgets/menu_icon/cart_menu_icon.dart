import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
class TCartCounterIcon extends StatelessWidget {
  const TCartCounterIcon({
    super.key,
    required this.iconColor,
    required this.onPressed,
  });

  final Color iconColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
            onPressed: onPressed,
            icon: Icon(
              Iconsax.shopping_bag,
              color: iconColor,
            )),
        // Number of items in the cart (hidden when it is empty)
        Obx(() {
          final count = CartController.instance.itemCount;
          if (count == 0) return const SizedBox.shrink();
          return Positioned(
          right: 0,
          child: Container(
            height: 18,
            width: 18,
            decoration: BoxDecoration(
              // Badge in the icon's colour so it shows on any background
              color: iconColor,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Center(
              child: Text(
                count > 99 ? '99+' : '$count',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge!
                    .apply(
                        color: iconColor.computeLuminance() > 0.5
                            ? Colors.black
                            : Colors.white,
                        fontSizeFactor: count > 9 ? 0.6 : 0.8),
              ),
            ),
          ),
        );
        }),
      ],
    );
  }
}