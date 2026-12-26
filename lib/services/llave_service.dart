import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Guarda la clave secreta de este teléfono y firma los retos del ESP32
class LlaveService {
  final FlutterSecureStorage _almacen = const FlutterSecureStorage();

  Future<bool> estaRegistrado() async =>
      await _almacen.read(key: 'clave') != null;

  Future<void> registrar(int usuario, String clave) async {
    await _almacen.write(key: 'usuario', value: '$usuario');
    await _almacen.write(key: 'clave', value: clave);
  }

  // Devuelve null si el teléfono no está registrado
  Future<String?> crearRespuesta(String nonce, String orden) async {
    final usuario = await _almacen.read(key: 'usuario');
    final clave = await _almacen.read(key: 'clave');
    if (usuario == null || clave == null) return null;

    final firma = Hmac(sha256, utf8.encode(clave))
        .convert(utf8.encode('$nonce:$orden'));

    return 'AUTH:$usuario:$orden:$firma';
  }
}
