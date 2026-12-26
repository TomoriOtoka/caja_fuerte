import 'dart:async';
import 'dart:convert';

import 'package:flutter_bluetooth_classic_serial/flutter_bluetooth_classic.dart';

class BluetoothService {
  final FlutterBluetoothClassic bluetooth =
  FlutterBluetoothClassic();

  List<BluetoothDevice> dispositivos = [];

  BluetoothDevice? dispositivoSeleccionado;

  StreamSubscription<BluetoothConnectionState>?
  conexionSubscription;

  StreamSubscription<BluetoothData>?
  datosSubscription;

  bool conectado = false;

  // Los datos pueden llegar en pedazos: se juntan hasta el salto de línea
  String _buffer = '';

  // ==========================
  // BLUETOOTH
  // ==========================

  Future<bool> verificarBluetooth() async {
    try {
      final bool disponible =
      await bluetooth.isBluetoothSupported();

      if (!disponible) {
        return false;
      }

      bool activo =
      await bluetooth.isBluetoothEnabled();

      if (!activo) {
        activo = await bluetooth.enableBluetooth();
      }

      return activo;
    } catch (e) {
      print('Error Bluetooth: $e');
      return false;
    }
  }

  // ==========================
  // BUSCAR DISPOSITIVOS
  // ==========================

  Future<List<BluetoothDevice>>
  buscarDispositivos() async {
    try {
      final lista =
      await bluetooth.getPairedDevices();

      BluetoothDevice? seleccionado;

      if (dispositivoSeleccionado != null) {
        for (final dispositivo in lista) {
          if (dispositivo.address ==
              dispositivoSeleccionado!.address) {
            seleccionado = dispositivo;
            break;
          }
        }
      }

      dispositivos = lista;
      dispositivoSeleccionado = seleccionado;

      return lista;
    } catch (e) {
      print('Error buscando dispositivos: $e');
      return [];
    }
  }

  // ==========================
  // CONECTAR
  // ==========================

  Future<bool> conectar() async {
    if (dispositivoSeleccionado == null) {
      return false;
    }

    try {
      final resultado = await bluetooth.connect(
        dispositivoSeleccionado!.address,
      );

      conectado = resultado;

      return resultado;
    } catch (e) {
      print('Error conectando: $e');
      return false;
    }
  }

  // ==========================
  // ENVIAR COMANDO
  // ==========================

  Future<bool> enviar(String comando) async {
    if (!conectado) {
      return false;
    }

    try {
      return await bluetooth.sendString(
        '$comando\n',
      );
    } catch (e) {
      print('Error enviando: $e');
      return false;
    }
  }

  // ==========================
  // ESCUCHAR CONEXIÓN
  // ==========================

  void escucharConexion(
      Function(bool) callback,
      ) {
    conexionSubscription =
        bluetooth.onConnectionChanged.listen(
              (estado) {
            conectado = estado.isConnected;

            callback(conectado);
          },
        );
  }

  // ==========================
  // ESCUCHAR ESP32
  // ==========================

  void escucharDatos(
      Function(String) callback,
      ) {
    datosSubscription =
        bluetooth.onDataReceived.listen(
              (data) {
            _buffer += utf8.decode(data.data, allowMalformed: true);

            int fin = _buffer.indexOf('\n');
            while (fin >= 0) {
              final String linea = _buffer.substring(0, fin).trim();
              _buffer = _buffer.substring(fin + 1);

              if (linea.isNotEmpty) {
                print('ESP32: $linea');
                callback(linea);
              }
              fin = _buffer.indexOf('\n');
            }
          },
        );
  }

  // ==========================
  // LIBERAR RECURSOS
  // ==========================

  void dispose() {
    conexionSubscription?.cancel();
    datosSubscription?.cancel();
    bluetooth.dispose();
  }
}