import 'package:flutter/material.dart';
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
        Positioned(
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
                "2",
                style: Theme.of(context)
                    .textTheme
                    .labelLarge!
                    .apply(
                        color: iconColor.computeLuminance() > 0.5
                            ? Colors.black
                            : Colors.white,
                        fontSizeFactor: 0.8),
              ),
            ),
          ),
        )
      ],
    );
  }
}