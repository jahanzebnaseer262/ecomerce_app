import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/constants/text_strings.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:url_launcher/url_launcher.dart';

/// Frequently asked questions and how to contact the shop.
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const _faq = <(String, String)>[
    ('How long does delivery take?',
        'Orders in Pakistan usually arrive within 3-5 working days. International orders take longer depending on the country.'),
    ('Which payment methods can I use?',
        'Cash on Delivery (addresses in Pakistan only) and credit or debit cards worldwide. Card payments are handled by Safepay; your card details are never shared with T-Store.'),
    ('How much is shipping?',
        'In Pakistan \$6, free when your order is \$100 or more after discounts. Other countries \$25.'),
    ('Why do I have 30 minutes to pay by card?',
        'Your items are reserved for you while you pay. If the payment is not completed in time, the order is cancelled automatically and the items go back on sale.'),
    ('How do coupons work?',
        'Copy a code from Profile > My Coupons and enter it at checkout. One coupon per order; the discount is shown before you place the order.'),
    ('Can I cancel an order?',
        'Yes, while it is pending and not paid: open My Orders, choose the order and tap Cancel Order. Paid card orders can be cancelled by contacting us.'),
    ('When do I get my refund?',
        'Refunds go back to the card you paid with. Banks usually show them within 5-10 business days.'),
    ('How do I delete my account?',
        'Open your profile (tap your name in Account) and choose Close Account. Your profile, addresses, cart and orders are deleted.'),
  ];

  Future<void> _email() async {
    final uri = Uri(
      scheme: 'mailto',
      path: TTexts.supportEmail,
      queryParameters: {'subject': 'T-Store support'},
    );
    if (!await launchUrl(uri)) {
      TLoaders.warningSnackBar(title: 'No email app', message: 'Write to us at ${TTexts.supportEmail}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: TAppBar(showBackArrow: true, title: Text('Help & Support', style: textTheme.headlineSmall)),
      body: ListView(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        children: [
          Text('Frequently asked questions', style: textTheme.titleLarge),
          const SizedBox(height: TSizes.spaceBtwItems),
          for (final (question, answer) in _faq)
            Card(
              margin: const EdgeInsets.only(bottom: TSizes.sm),
              child: ExpansionTile(
                shape: const Border(),
                title: Text(question, style: textTheme.titleSmall),
                childrenPadding: const EdgeInsets.fromLTRB(TSizes.md, 0, TSizes.md, TSizes.md),
                expandedAlignment: Alignment.centerLeft,
                children: [Text(answer, style: textTheme.bodyMedium)],
              ),
            ),
          const SizedBox(height: TSizes.spaceBtwSections),
          Text('Still need help?', style: textTheme.titleLarge),
          const SizedBox(height: TSizes.spaceBtwItems / 2),
          Text('Write to us and we will reply as soon as possible.', style: textTheme.bodyMedium),
          const SizedBox(height: TSizes.spaceBtwItems),
          ElevatedButton.icon(
            onPressed: _email,
            icon: const Icon(Iconsax.sms, color: TColors.white),
            label: const Text('Email ${TTexts.supportEmail}'),
          ),
        ],
      ),
    );
  }
}
