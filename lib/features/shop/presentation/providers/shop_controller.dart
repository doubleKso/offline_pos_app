import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/shop.dart';
import '../../domain/usecases/shop_usecases.dart';

enum ShopStatus {
  initial,
  loading,
  loaded,
  saving,
  error,
}

class ShopState {
  final ShopStatus status;
  final Shop shop;
  final String? successMessage;
  final String? errorMessage;

  const ShopState({
    this.status = ShopStatus.initial,
    this.shop = const Shop(),
    this.successMessage,
    this.errorMessage,
  });

  ShopState copyWith({
    ShopStatus? status,
    Shop? shop,
    String? successMessage,
    String? errorMessage,
    bool clearSuccessMessage = false,
    bool clearErrorMessage = false,
  }) {
    return ShopState(
      status: status ?? this.status,
      shop: shop ?? this.shop,
      successMessage:
          clearSuccessMessage ? null : (successMessage ?? this.successMessage),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ShopController extends StateNotifier<ShopState> {
  final GetShopUseCase _getShopUseCase;
  final UpdateShopUseCase _updateShopUseCase;

  ShopController({
    required GetShopUseCase getShopUseCase,
    required UpdateShopUseCase updateShopUseCase,
  })  : _getShopUseCase = getShopUseCase,
        _updateShopUseCase = updateShopUseCase,
        super(const ShopState()) {
    loadShop();
  }

  Future<void> loadShop({bool showLoader = true}) async {
    state = state.copyWith(
      status: showLoader ? ShopStatus.loading : state.status,
      clearErrorMessage: true,
    );

    final result = await _getShopUseCase(NoParams());
    result.fold(
      (failure) {
        state = state.copyWith(
          status: ShopStatus.error,
          errorMessage: failure.message,
        );
      },
      (shop) {
        state = state.copyWith(
          status: ShopStatus.loaded,
          shop: shop,
          clearErrorMessage: true,
        );
      },
    );
  }

  Future<void> updateShop(Shop shop) async {
    state = state.copyWith(
      status: ShopStatus.saving,
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );

    final result = await _updateShopUseCase(shop);
    result.fold(
      (failure) {
        state = state.copyWith(
          status: ShopStatus.error,
          errorMessage: failure.message,
        );
      },
      (_) {
        state = state.copyWith(
          status: ShopStatus.loaded,
          shop: shop,
          successMessage: 'Shop details saved!',
          clearErrorMessage: true,
        );
      },
    );
  }

  void clearFeedback() {
    state = state.copyWith(
      clearErrorMessage: true,
      clearSuccessMessage: true,
    );
  }
}

final shopControllerProvider =
    StateNotifierProvider<ShopController, ShopState>((ref) {
  return ShopController(
    getShopUseCase: ref.watch(getShopUseCaseProvider),
    updateShopUseCase: ref.watch(updateShopUseCaseProvider),
  );
});