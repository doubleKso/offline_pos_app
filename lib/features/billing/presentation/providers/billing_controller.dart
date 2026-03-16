import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/hive_database.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../domain/entities/cart_item.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/domain/usecases/product_usecases.dart';

class BillingState {
  final List<CartItem> cartItems;
  final String? errorMessage;
  final bool isPrinting;
  final bool printSuccess;

  const BillingState({
    this.cartItems = const [],
    this.errorMessage,
    this.isPrinting = false,
    this.printSuccess = false,
  });

  double get totalAmount => cartItems.fold(0, (sum, item) => sum + item.total);

  BillingState copyWith({
    List<CartItem>? cartItems,
    String? errorMessage,
    bool? isPrinting,
    bool? printSuccess,
    bool clearErrorMessage = false,
    bool clearPrintSuccess = false,
  }) {
    return BillingState(
      cartItems: cartItems ?? this.cartItems,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      isPrinting: isPrinting ?? this.isPrinting,
      printSuccess:
          clearPrintSuccess ? false : (printSuccess ?? this.printSuccess),
    );
  }
}

class BillingController extends StateNotifier<BillingState> {
  final GetProductByBarcodeUseCase _getProductByBarcodeUseCase;

  BillingController({
    required GetProductByBarcodeUseCase getProductByBarcodeUseCase,
  })  : _getProductByBarcodeUseCase = getProductByBarcodeUseCase,
        super(const BillingState());

  Future<void> scanBarcode(String barcode) async {
    final result = await _getProductByBarcodeUseCase(barcode);
    result.fold(
      (failure) {
        state = state.copyWith(errorMessage: 'Product not found: $barcode');
      },
      (product) {
        addProductToCart(product);
      },
    );
  }

  void addProductToCart(Product product) {
    final existingIndex =
        state.cartItems.indexWhere((item) => item.product.id == product.id);

    if (existingIndex >= 0) {
      final updatedItems = List<CartItem>.from(state.cartItems);
      final existingItem = updatedItems[existingIndex];
      updatedItems[existingIndex] =
          existingItem.copyWith(quantity: existingItem.quantity + 1);
      state = state.copyWith(
        cartItems: updatedItems,
        clearErrorMessage: true,
      );
      return;
    }

    final newItem = CartItem(product: product);
    state = state.copyWith(
      cartItems: [...state.cartItems, newItem],
      clearErrorMessage: true,
    );
  }

  void removeProductFromCart(String productId) {
    final updatedList =
        state.cartItems.where((item) => item.product.id != productId).toList();
    state = state.copyWith(cartItems: updatedList);
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeProductFromCart(productId);
      return;
    }

    final index =
        state.cartItems.indexWhere((item) => item.product.id == productId);
    if (index < 0) {
      return;
    }

    final items = List<CartItem>.from(state.cartItems);
    items[index] = items[index].copyWith(quantity: quantity);
    state = state.copyWith(cartItems: items);
  }

  void clearCart() {
    state = const BillingState();
  }

  void clearFeedback() {
    state = state.copyWith(
      clearErrorMessage: true,
      clearPrintSuccess: true,
    );
  }

  Future<void> printReceipt({
    required String shopName,
    required String address1,
    required String address2,
    required String phone,
    required String footer,
  }) async {
    final printerHelper = PrinterHelper();

    if (!printerHelper.isConnected) {
      final savedMac = HiveDatabase.settingsBox.get('printer_mac');
      if (savedMac != null) {
        final connected = await printerHelper.connect(savedMac);
        if (!connected) {
          state = state.copyWith(
            errorMessage: 'Failed to auto-connect to printer!',
          );
          return;
        }
      } else {
        state = state.copyWith(
          errorMessage: 'Printer not connected & no saved printer found!',
        );
        return;
      }
    }

    state = state.copyWith(
      isPrinting: true,
      printSuccess: false,
      clearErrorMessage: true,
    );

    try {
      final items = state.cartItems
          .map(
            (item) => {
              'name': item.product.name,
              'qty': item.quantity,
              'price': item.product.price,
              'total': item.total,
            },
          )
          .toList();

      await printerHelper.printReceipt(
        shopName: shopName,
        address1: address1,
        address2: address2,
        phone: phone,
        items: items,
        total: state.totalAmount,
        footer: footer,
      );

      state = state.copyWith(
        isPrinting: false,
        printSuccess: true,
      );
    } catch (error) {
      state = state.copyWith(
        isPrinting: false,
        errorMessage: 'Print failed: $error',
      );
    }
  }
}

final billingControllerProvider =
    StateNotifierProvider<BillingController, BillingState>((ref) {
  return BillingController(
    getProductByBarcodeUseCase: ref.watch(getProductByBarcodeUseCaseProvider),
  );
});