import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/product.dart';
import '../../domain/usecases/product_usecases.dart';

enum ProductStatus {
  initial,
  loading,
  loaded,
  error,
}

class ProductState {
  final ProductStatus status;
  final List<Product> products;
  final String? successMessage;
  final String? errorMessage;
  final bool isMutating;

  const ProductState({
    this.status = ProductStatus.initial,
    this.products = const [],
    this.successMessage,
    this.errorMessage,
    this.isMutating = false,
  });

  ProductState copyWith({
    ProductStatus? status,
    List<Product>? products,
    String? successMessage,
    String? errorMessage,
    bool? isMutating,
    bool clearSuccessMessage = false,
    bool clearErrorMessage = false,
  }) {
    return ProductState(
      status: status ?? this.status,
      products: products ?? this.products,
      successMessage:
          clearSuccessMessage ? null : (successMessage ?? this.successMessage),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      isMutating: isMutating ?? this.isMutating,
    );
  }
}

class ProductController extends StateNotifier<ProductState> {
  final GetProductsUseCase _getProductsUseCase;
  final AddProductUseCase _addProductUseCase;
  final UpdateProductUseCase _updateProductUseCase;
  final DeleteProductUseCase _deleteProductUseCase;

  ProductController({
    required GetProductsUseCase getProductsUseCase,
    required AddProductUseCase addProductUseCase,
    required UpdateProductUseCase updateProductUseCase,
    required DeleteProductUseCase deleteProductUseCase,
  })  : _getProductsUseCase = getProductsUseCase,
        _addProductUseCase = addProductUseCase,
        _updateProductUseCase = updateProductUseCase,
        _deleteProductUseCase = deleteProductUseCase,
        super(const ProductState()) {
    loadProducts();
  }

  Future<void> loadProducts({bool showLoader = true}) async {
    state = state.copyWith(
      status: showLoader ? ProductStatus.loading : state.status,
      clearErrorMessage: true,
    );

    final result = await _getProductsUseCase(NoParams());
    result.fold(
      (failure) {
        state = state.copyWith(
          status: ProductStatus.error,
          errorMessage: failure.message,
          isMutating: false,
        );
      },
      (products) {
        state = state.copyWith(
          status: ProductStatus.loaded,
          products: products,
          isMutating: false,
          clearErrorMessage: true,
        );
      },
    );
  }

  Future<void> addProduct(Product product) async {
    state = state.copyWith(
      isMutating: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final result = await _addProductUseCase(product);
    await result.fold(
      (failure) async {
        state = state.copyWith(
          isMutating: false,
          errorMessage: failure.message,
        );
      },
      (_) async {
        await _reloadWithSuccess('Product added successfully');
      },
    );
  }

  Future<void> updateProduct(Product product) async {
    state = state.copyWith(
      isMutating: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final result = await _updateProductUseCase(product);
    await result.fold(
      (failure) async {
        state = state.copyWith(
          isMutating: false,
          errorMessage: failure.message,
        );
      },
      (_) async {
        await _reloadWithSuccess('Product updated successfully');
      },
    );
  }

  Future<void> deleteProduct(String id) async {
    state = state.copyWith(
      isMutating: true,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final result = await _deleteProductUseCase(id);
    await result.fold(
      (failure) async {
        state = state.copyWith(
          isMutating: false,
          errorMessage: failure.message,
        );
      },
      (_) async {
        await _reloadWithSuccess('Product deleted successfully');
      },
    );
  }

  void clearFeedback() {
    state = state.copyWith(
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );
  }

  Future<void> _reloadWithSuccess(String message) async {
    final result = await _getProductsUseCase(NoParams());
    result.fold(
      (failure) {
        state = state.copyWith(
          status: ProductStatus.error,
          isMutating: false,
          errorMessage: failure.message,
        );
      },
      (products) {
        state = state.copyWith(
          status: ProductStatus.loaded,
          products: products,
          isMutating: false,
          successMessage: message,
          clearErrorMessage: true,
        );
      },
    );
  }
}

final productControllerProvider =
    StateNotifierProvider<ProductController, ProductState>((ref) {
  return ProductController(
    getProductsUseCase: ref.watch(getProductsUseCaseProvider),
    addProductUseCase: ref.watch(addProductUseCaseProvider),
    updateProductUseCase: ref.watch(updateProductUseCaseProvider),
    deleteProductUseCase: ref.watch(deleteProductUseCaseProvider),
  );
});