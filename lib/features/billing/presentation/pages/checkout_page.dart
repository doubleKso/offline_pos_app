import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../shop/presentation/providers/shop_controller.dart';
import '../providers/billing_controller.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  @override
  Widget build(BuildContext context) {
    final billingState = ref.watch(billingControllerProvider);
    final shopState = ref.watch(shopControllerProvider);
    final shop = shopState.shop;

    ref.listen<BillingState>(billingControllerProvider, (previous, next) {
      if (previous?.printSuccess != next.printSuccess && next.printSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Printed successfully'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF2CBE8C),
          ),
        );
        Future<void>(() {
          if (!mounted) {
            return;
          }
          ref.read(billingControllerProvider.notifier).clearFeedback();
        });
      }

      if (previous?.errorMessage != next.errorMessage &&
          next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFD94578),
          ),
        );
        Future<void>(() {
          if (!mounted) {
            return;
          }
          ref.read(billingControllerProvider.notifier).clearFeedback();
        });
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        ref.read(billingControllerProvider.notifier).clearCart();
        context.go('/');
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Checkout'),
          leading: IconButton(
            onPressed: () {
              ref.read(billingControllerProvider.notifier).clearCart();
              context.go('/');
            },
            icon: const Icon(Icons.chevron_left_rounded, size: 30),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF8F6FF),
                Color(0xFFF6FBFF),
              ],
            ),
          ),
          child: billingState.cartItems.isEmpty
              ? _buildEmptyCheckout(context)
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        child: Column(
                          children: [
                            _buildItemsCard(context, billingState),
                            const SizedBox(height: 14),
                            if (shop.upiId.isNotEmpty)
                              _buildQrCard(
                                context,
                                upiId: shop.upiId,
                                shopName:
                                    shop.name.isEmpty ? 'My Shop' : shop.name,
                                amount: billingState.totalAmount,
                              ),
                            const SizedBox(height: 110),
                          ],
                        ),
                      ),
                    ),
                    _buildBottomTotal(
                      context,
                      billingState.totalAmount,
                      onPrint: () {
                        if (shop.name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Please complete shop details first'),
                              backgroundColor: Color(0xFFD94578),
                            ),
                          );
                          return;
                        }

                        ref
                            .read(billingControllerProvider.notifier)
                            .printReceipt(
                              shopName: shop.name,
                              address1: shop.addressLine1,
                              address2: shop.addressLine2,
                              phone: shop.phoneNumber,
                              footer: shop.footerText,
                            );
                      },
                      isLoading: billingState.isPrinting,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildEmptyCheckout(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppTheme.secondaryColor.withValues(alpha: 0.22),
                    AppTheme.accentColor.withValues(alpha: 0.22),
                  ],
                ),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.receipt_long_rounded,
                size: 42,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No items to checkout',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Go back and scan products first.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: const Color(0xFF7A80A2)),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => context.go('/'),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Back To Scanner'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsCard(BuildContext context, BillingState billingState) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8E9FF)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: AppTheme.highlightColor.withValues(alpha: 0.18),
                  ),
                  child: const Icon(
                    Icons.inventory_2_rounded,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Order Items',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            itemCount: billingState.cartItems.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = billingState.cartItems[index];
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: const Color(0xFFF9FAFF),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity} x ${item.product.name}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '₹${item.total.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQrCard(
    BuildContext context, {
    required String upiId,
    required String shopName,
    required double amount,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8E9FF)),
      ),
      child: Column(
        children: [
          Text(
            'Scan & Pay',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 190,
            height: 190,
            child: PrettyQrView.data(
              data:
                  'upi://pay?pa=$upiId&pn=$shopName&am=${amount.toStringAsFixed(2)}&cu=INR',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomTotal(
    BuildContext context,
    double total, {
    required VoidCallback onPrint,
    required bool isLoading,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Grand Total',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: const Color(0xFF69709A),
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  '₹${total.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),
          PrimaryButton(
            onPressed: onPrint,
            label: 'Print Receipt',
            icon: Icons.print_rounded,
            isLoading: isLoading,
          ),
        ],
      ),
    );
  }
}