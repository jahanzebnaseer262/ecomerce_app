import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../utils/constants/colors.dart';
import '../../utils/constants/size.dart';
class TRoundedImage extends StatelessWidget {
  const TRoundedImage({
    super.key,
    this.height,
    this.width ,
    required this.imageUrl,
    this.applyRadius = true,
    this.border,
    this.backgroundColor = TColors.light,
    this.fit= BoxFit.contain,
    this.padding,
    this.isNetworkImage = false,
    this.onPressed,
    this.borderRadius = TSizes.md,
    this.fallbackAsset,
  });

  /// Picture shown when [imageUrl] is empty or fails to load
  /// (e.g. the default avatar for a user without a profile picture).
  final String? fallbackAsset;

  final double? height, width;
  final String imageUrl;
  final bool applyRadius;
  final BoxBorder? border;
  final Color backgroundColor;
  final BoxFit? fit;
  final EdgeInsetsGeometry? padding;
  final bool isNetworkImage;
  final VoidCallback? onPressed;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: width,
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          border: border,
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: ClipRRect(
            borderRadius: applyRadius
                ? BorderRadius.circular(borderRadius)
                : BorderRadius.zero,
            child: imageUrl.trim().isEmpty
                ? _fallback()
                : Image(
                    fit: fit,
                    // Network pictures are cached on the device after the first download
                    image: isNetworkImage
                        ? CachedNetworkImageProvider(imageUrl)
                        : AssetImage(imageUrl) as ImageProvider,
                    errorBuilder: (_, __, ___) => _fallback(),
                  )),
      ),
    );
  }

  Widget _fallback() {
    if (fallbackAsset != null) {
      return Image(fit: BoxFit.cover, image: AssetImage(fallbackAsset!));
    }
    return const Center(child: Icon(Icons.image_not_supported_outlined, color: TColors.darkGrey));
  }
}