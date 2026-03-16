import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/input_label.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/shop.dart';
import '../providers/shop_controller.dart';

class ShopDetailsPage extends ConsumerStatefulWidget {
  const ShopDetailsPage({super.key});

  @override
  ConsumerState<ShopDetailsPage> createState() => _ShopDetailsPageState();
}

class _ShopDetailsPageState extends ConsumerState<ShopDetailsPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _address1Controller;
  late final TextEditingController _address2Controller;
  late final TextEditingController _phoneController;
  late final TextEditingController _upiController;
  late final TextEditingController _footerController;

  bool _didPopulate = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _address1Controller = TextEditingController();
    _address2Controller = TextEditingController();
    _phoneController = TextEditingController();
    _upiController = TextEditingController();
    _footerController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _phoneController.dispose();
    _upiController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  void _populateControllers(Shop shop) {
    if (_didPopulate) {
      return;
    }

    _nameController.text = shop.name;
    _address1Controller.text = shop.addressLine1;
    _address2Controller.text = shop.addressLine2;
    _phoneController.text = shop.phoneNumber;
    _upiController.text = shop.upiId;
    _footerController.text = shop.footerText;

    _didPopulate = true;
  }

  void _saveShop() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final shop = Shop(
      name: _nameController.text.trim(),
      addressLine1: _address1Controller.text.trim(),
      addressLine2: _address2Controller.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      upiId: _upiController.text.trim(),
      footerText: _footerController.text.trim(),
    );

    ref.read(shopControllerProvider.notifier).updateShop(shop);
  }

  @override
  Widget build(BuildContext context) {
    final shopState = ref.watch(shopControllerProvider);

    if (!_didPopulate && shopState.status == ShopStatus.loaded) {
      _populateControllers(shopState.shop);
    }

    ref.listen<ShopState>(shopControllerProvider, (previous, next) {
      if (!_didPopulate && next.status == ShopStatus.loaded) {
        _populateControllers(next.shop);
      }

      if (previous?.successMessage != next.successMessage &&
          next.successMessage != null) {
        final router = GoRouter.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.successMessage!),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF2CBE8C),
          ),
        );
        Future<void>(() {
          if (!mounted) {
            return;
          }
          ref.read(shopControllerProvider.notifier).clearFeedback();
          router.pop();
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
          ref.read(shopControllerProvider.notifier).clearFeedback();
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop Details'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF9F7FF),
              Color(0xFFF5FBFF),
            ],
          ),
        ),
        child: shopState.status == ShopStatus.loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 130),
                child: Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFE6E9FF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Business profile',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'These details appear on receipts and payments.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: const Color(0xFF7A80A2)),
                        ),
                        const SizedBox(height: 16),
                        const InputLabel(text: 'Shop Name'),
                        _buildTextField(
                          controller: _nameController,
                          hint: 'e.g. Sunny Mart',
                          validator: AppValidators.required('Required'),
                        ),
                        const SizedBox(height: 14),
                        const InputLabel(text: 'Address Line 1'),
                        _buildTextField(
                          controller: _address1Controller,
                          hint: 'Street / Area',
                          validator: AppValidators.required('Required'),
                        ),
                        const SizedBox(height: 14),
                        const InputLabel(text: 'Address Line 2 (Optional)'),
                        _buildTextField(
                          controller: _address2Controller,
                          hint: 'City / Postal code',
                        ),
                        const SizedBox(height: 14),
                        const InputLabel(text: 'Phone Number'),
                        _buildTextField(
                          controller: _phoneController,
                          hint: '+91 90000 00000',
                          keyboardType: TextInputType.phone,
                          validator: AppValidators.required('Required'),
                        ),
                        const SizedBox(height: 14),
                        const InputLabel(text: 'UPI ID'),
                        _buildTextField(
                          controller: _upiController,
                          hint: 'shopname@bank',
                        ),
                        const SizedBox(height: 14),
                        const InputLabel(text: 'Receipt Footer'),
                        _buildTextField(
                          controller: _footerController,
                          hint: 'Thank you, visit again!',
                          maxLines: 2,
                          maxLength: 60,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
      bottomNavigationBar: PrimaryButton(
        onPressed: shopState.status == ShopStatus.saving ? null : _saveShop,
        icon: Icons.save_rounded,
        label: 'Save Details',
        isLoading: shopState.status == ShopStatus.saving,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.words,
      validator: validator,
      decoration: InputDecoration(hintText: hint),
    );
  }
}