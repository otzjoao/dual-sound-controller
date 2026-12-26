import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../services/bluetooth_service.dart' as app_bluetooth;
import '../widgets/device_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final app_bluetooth.BluetoothService _bluetoothService =
      app_bluetooth.BluetoothService();

  // Inicia ou interrompe a busca BLE.
  Future<void> _toggleScan(bool isScanning) async {
    try {
      if (isScanning) {
        await _bluetoothService.stopScan();
        return;
      }

      // Verifica se o Bluetooth está ligado.
      // Consulta o estado recebido pela biblioteca Bluetooth.
      final bluetoothState = await _bluetoothService.getCurrentAdapterState();

      if (bluetoothState != BluetoothAdapterState.on) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Estado do Bluetooth: $bluetoothState')),
        );
        return;
      }

      await _bluetoothService.startScan();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível buscar dispositivos: $error')),
      );
    }
  }

  @override
  void dispose() {
    // Interrompe a busca quando a tela for descartada.
    unawaited(_bluetoothService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dual Sound',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Seus dispositivos',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Encontre dispositivos Bluetooth Low Energy.',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            ),
            const SizedBox(height: 24),

            // Mantém a área dos dispositivos conectados.
            const DeviceCard(
              name: 'Nenhum dispositivo conectado',
              connected: false,
            ),

            const SizedBox(height: 24),

            // Atualiza o botão conforme o estado da busca.
            StreamBuilder<bool>(
              stream: _bluetoothService.isScanning,
              initialData: false,
              builder: (context, snapshot) {
                final isScanning = snapshot.data ?? false;

                return SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _toggleScan(isScanning),
                    icon: Icon(
                      isScanning
                          ? Icons.stop_circle_outlined
                          : Icons.bluetooth_searching,
                    ),
                    label: Text(
                      isScanning ? 'Interromper busca' : 'Buscar dispositivos',
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            const Text(
              'Dispositivos encontrados',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Atualiza a lista conforme os dispositivos são encontrados.
            Expanded(
              child: StreamBuilder<List<ScanResult>>(
                stream: _bluetoothService.scanResults,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Erro ao receber os resultados da busca.'),
                    );
                  }

                  final results = snapshot.data ?? [];

                  if (results.isEmpty) {
                    return Center(
                      child: Text(
                        'Nenhum dispositivo encontrado ainda.',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final result = results[index];

                      // Usa o nome anunciado; se estiver vazio, tenta o nome
                      // do sistema e, por último, o identificador Bluetooth.
                      final name = result.advertisementData.advName.isNotEmpty
                          ? result.advertisementData.advName
                          : result.device.platformName.isNotEmpty
                          ? result.device.platformName
                          : result.device.remoteId.str;

                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.bluetooth,
                            color: Colors.green,
                          ),
                          title: Text(name),
                          subtitle: Text(
                            'Sinal: ${result.rssi} dBm\n'
                            'ID: ${result.device.remoteId.str}',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
