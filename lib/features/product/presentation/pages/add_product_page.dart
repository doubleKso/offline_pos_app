import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/input_label.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/product.dart';
import '../providers/product_controller.dart';

class AddProductPage extends ConsumerStatefulWidget {
  const AddProductPage({super.key});

  @override
  ConsumerState<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends ConsumerState<AddProductPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String _name = '';
  String _barcode = '';
  double _price = 0;

  Future<void> _scanBarcode() async {
    final result = await context.push<String>('/scanner');
    if (result == null || result.isEmpty) {
      return;
    }

    setState(() {
      _barcode = result;
    });
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    form.save();

    final products = ref.read(productControllerProvider).products;
    final existing =
        products.where((item) => item.barcode == _barcode).firstOrNull;
    if (existing != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Barcode "$_barcode" already exists.'),
          backgroundColor: const Color(0xFFD94578),
        ),
      );
      return;
    }

    final product = Product(
      id: const Uuid().v4(),
      name: _name,
      barcode: _barcode,
      price: _price,
    );

    ref.read(productControllerProvider.notifier).addProduct(product);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Product'),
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
        child: SafeArea(
          child: SingleChildScrollView(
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
                      'Add a fresh item',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Use scanner for quick barcode entry.',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: const Color(0xFF7A80A2)),
                    ),
                    const SizedBox(height: 16),
                    const InputLabel(text: 'Barcode'),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: ValueKey(_barcode),
                            initialValue: _barcode,
                            decoration: const InputDecoration(
                              hintText: 'Scan or type barcode',
                            ),
                            validator:
                                AppValidators.required('Please enter barcode'),
                            onSaved: (value) => _barcode = value!.trim(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          onPressed: _scanBarcode,
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const InputLabel(text: 'Product Name'),
                    TextFormField(
                      decoration: const InputDecoration(
                        hintText: 'e.g. Strawberry Cookies',
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: AppValidators.required('Please enter name'),
                      onSaved: (value) => _name = value!.trim(),
                    ),
                    const SizedBox(height: 16),
                    const InputLabel(text: 'Price'),
                    TextFormField(
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        hintText: '0.00',
                        prefixText: '₹ ',
                      ),
                      validator: AppValidators.price,
                      onSaved: (value) => _price = double.parse(value!.trim()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: PrimaryButton(
        onPressed: _submit,
        icon: Icons.add_circle_outline_rounded,
        label: 'Add Product',
      ),
    );
  }
}