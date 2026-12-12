import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../utils/constants/size.dart';

/// One row on the profile screen: title, value and an optional action
/// button (edit arrow or copy). Rows without [onPressed] show no button.
class ProfileMenu extends StatelessWidget {
  const ProfileMenu({
    super.key,
    this.icon = Iconsax.arrow_right_34,
    this.onPressed,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String title, value;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TSizes.xs),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(title, style: Theme.of(context).textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(value, style: Theme.of(context).textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Same width on every row so the values line up
            SizedBox(
              width: 40,
              height: 40,
              child: onPressed == null
                  ? null
                  : IconButton(
                      onPressed: onPressed,
                      icon: Icon(icon, size: 20),
                      padding: EdgeInsets.zero,
                      tooltip: icon == Iconsax.copy ? 'Copy' : 'Edit',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
