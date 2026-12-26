import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Centraliza as operações Bluetooth para não deixar
/// toda a lógica de comunicação dentro da interface.
class BluetoothService {
  /// Informa se o Bluetooth está ligado.
  Stream<BluetoothAdapterState> get adapterState =>
      FlutterBluePlus.adapterState;

  /// Emite os dispositivos encontrados durante a busca.
  Stream<List<ScanResult>> get scanResults => FlutterBluePlus.scanResults;

  /// Informa se uma busca está em andamento.
  Stream<bool> get isScanning => FlutterBluePlus.isScanning;

  /// Inicia a busca por dispositivos BLE.
  Future<void> startScan() async {
    // Evita iniciar uma nova busca se já existir uma em andamento.
    if (FlutterBluePlus.isScanningNow) {
      return;
    }

    await FlutterBluePlus.startScan(
      // Limita cada busca a 15 segundos.
      timeout: const Duration(seconds: 15),
    );
  }

  /// Interrompe a busca atual.
  Future<void> stopScan() async {
    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }
  }

  /// Libera recursos associados às assinaturas, quando necessário.
  Future<void> dispose() async {
    await stopScan();
  }

  // Consulta o estado atual informado pelo adaptador Bluetooth.
  Future<BluetoothAdapterState> getCurrentAdapterState() async {
    // Usa o estado atual se a biblioteca já o conhece.
    final currentState = FlutterBluePlus.adapterStateNow;

    if (currentState != BluetoothAdapterState.unknown) {
      return currentState;
    }

    // Aguarda uma atualização por até 5 segundos.
    try {
      return await FlutterBluePlus.adapterState
          .firstWhere((state) => state != BluetoothAdapterState.unknown)
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // Retorna o último estado conhecido se não houver atualização.
      return FlutterBluePlus.adapterStateNow;
    }
  }
}
