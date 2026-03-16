import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../../core/providers/app_providers.dart';
import '../../domain/repositories/printer_repository.dart';

enum PrinterStatus {
  initial,
  scanning,
  scanSuccess,
  scanFailure,
  connecting,
  connected,
  connectionFailure,
  disconnected,
  testPrinting,
}

class PrinterState {
  final PrinterStatus status;
  final String? connectedMac;
  final String? connectedName;
  final List<BluetoothInfo> devices;
  final String? errorMessage;

  const PrinterState({
    this.status = PrinterStatus.initial,
    this.connectedMac,
    this.connectedName,
    this.devices = const [],
    this.errorMessage,
  });

  PrinterState copyWith({
    PrinterStatus? status,
    String? connectedMac,
    String? connectedName,
    List<BluetoothInfo>? devices,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return PrinterState(
      status: status ?? this.status,
      connectedMac: connectedMac ?? this.connectedMac,
      connectedName: connectedName ?? this.connectedName,
      devices: devices ?? this.devices,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PrinterController extends StateNotifier<PrinterState> {
  final PrinterRepository _repository;

  PrinterController({required PrinterRepository repository})
      : _repository = repository,
        super(
          PrinterState(
            connectedMac: repository.getSavedPrinterMac(),
            connectedName: repository.getSavedPrinterName(),
          ),
        );

  Future<void> refresh() async {
    state = state.copyWith(
      status: PrinterStatus.scanning,
      clearErrorMessage: true,
    );

    try {
      final devices = await _repository.scanDevices();
      if (devices.isEmpty) {
        state = state.copyWith(
          status: PrinterStatus.scanFailure,
          devices: const [],
          errorMessage: 'No paired devices found.',
        );
        return;
      }

      for (final device in devices) {
        final connected = await _repository.connect(device.macAdress);
        if (connected) {
          await _repository.savePrinterData(device.macAdress, device.name);
          state = state.copyWith(
            status: PrinterStatus.connected,
            connectedMac: device.macAdress,
            connectedName: device.name,
            devices: devices,
            clearErrorMessage: true,
          );
          return;
        }
      }

      state = state.copyWith(
        status: PrinterStatus.scanFailure,
        devices: devices,
        errorMessage: 'Could not connect to any paired device.',
      );
    } catch (error) {
      state = state.copyWith(
        status: PrinterStatus.scanFailure,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> scanPrinters() async {
    state = state.copyWith(
      status: PrinterStatus.scanning,
      clearErrorMessage: true,
    );

    try {
      final devices = await _repository.scanDevices();
      state = state.copyWith(
        status: PrinterStatus.scanSuccess,
        devices: devices,
      );
    } catch (error) {
      state = state.copyWith(
        status: PrinterStatus.scanFailure,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> connect({required String mac, required String name}) async {
    state = state.copyWith(
      status: PrinterStatus.connecting,
      clearErrorMessage: true,
    );

    final success = await _repository.connect(mac);
    if (success) {
      await _repository.savePrinterData(mac, name);
      state = state.copyWith(
        status: PrinterStatus.connected,
        connectedMac: mac,
        connectedName: name,
      );
      return;
    }

    state = state.copyWith(
      status: PrinterStatus.connectionFailure,
      errorMessage: 'Failed to connect to printer',
    );
  }

  Future<void> disconnect() async {
    await _repository.disconnect();
    await _repository.clearPrinterData();
    state = PrinterState(
      status: PrinterStatus.disconnected,
      devices: state.devices,
    );
  }

  Future<void> testPrint(String shopName) async {
    state = state.copyWith(status: PrinterStatus.testPrinting);
    await _repository.testPrint(shopName);
    state = state.copyWith(status: PrinterStatus.scanSuccess);
  }

  void clearError() {
    state = state.copyWith(clearErrorMessage: true);
  }
}

final printerControllerProvider =
    StateNotifierProvider<PrinterController, PrinterState>((ref) {
  return PrinterController(
    repository: ref.watch(printerRepositoryProvider),
  );
});