import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/product.dart';
import '../providers/product_controller.dart';

class ProductListPage extends ConsumerStatefulWidget {
  const ProductListPage({super.key});

  @override
  ConsumerState<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends ConsumerState<ProductListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _scanQR(List<Product> products) async {
    final barcode = await context.push<String>('/scanner');
    if (barcode == null || barcode.isEmpty) {
      return;
    }

    final matchedProduct =
        products.where((p) => p.barcode == barcode).firstOrNull;
    _searchController.text = matchedProduct?.name ?? barcode;
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productControllerProvider);

    ref.listen<ProductState>(productControllerProvider, (previous, next) {
      if (previous?.successMessage != next.successMessage &&
          next.successMessage != null) {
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
          ref.read(productControllerProvider.notifier).clearFeedback();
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
          ref.read(productControllerProvider.notifier).clearFeedback();
        });
      }
    });

    final filteredProducts = productState.products
        .where(
          (product) =>
              product.name.toLowerCase().contains(_searchQuery) ||
              product.barcode.toLowerCase().contains(_searchQuery),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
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
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: _buildSearchRow(productState.products),
            ),
            Expanded(
              child: Builder(
                builder: (context) {
                  if (productState.status == ProductStatus.loading &&
                      productState.products.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (productState.products.isEmpty) {
                    return _buildEmptyState(
                      icon: Icons.inventory_2_rounded,
                      title: 'No products yet',
                      subtitle: 'Tap the + button to add your first product.',
                    );
                  }

                  if (filteredProducts.isEmpty) {
                    return _buildEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No matches',
                      subtitle: 'Try another name or barcode.',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () => ref
                        .read(productControllerProvider.notifier)
                        .loadProducts(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
                      itemCount: filteredProducts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final product = filteredProducts[index];
                        return _buildProductCard(product);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/products/add'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
    );
  }

  Widget _buildSearchRow(List<Product> products) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E8FF)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Search name or barcode',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: () => _scanQR(products),
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5E8FF)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [
                  AppTheme.accentColor.withValues(alpha: 0.3),
                  AppTheme.secondaryColor.withValues(alpha: 0.3),
                ],
              ),
            ),
            child: const Icon(
              Icons.shopping_basket_rounded,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Barcode: ${product.barcode}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF7A80A2),
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '₹${product.price.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryColor,
                      ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton.filledTonal(
                onPressed: () {
                  context.push('/products/edit/${product.id}', extra: product);
                },
                icon: const Icon(Icons.edit_rounded),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () => _confirmDelete(context, product),
                icon: const Icon(Icons.delete_outline_rounded),
                color: const Color(0xFFD94578),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppTheme.secondaryColor.withValues(alpha: 0.2),
                    AppTheme.accentColor.withValues(alpha: 0.2),
                  ],
                ),
              ),
              child: Icon(icon, size: 40, color: AppTheme.primaryColor),
            ),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: const Color(0xFF7A80A2)),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Product product) {
    showDialog<void>(
      context: context,
      builder: (innerContext) {
        return AlertDialog(
          title: const Text('Delete Product'),
          content: Text('Remove ${product.name} from your catalog?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(innerContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD94578),
              ),
              onPressed: () {
                ref
                    .read(productControllerProvider.notifier)
                    .deleteProduct(product.id);
                Navigator.pop(innerContext);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}