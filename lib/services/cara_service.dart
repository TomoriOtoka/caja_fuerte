import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class Rostro {
  Rostro(this.vector, this.ojoIzq, this.ojoDer);

  final List<double> vector;
  final double ojoIzq;
  final double ojoDer;

  bool get ojosAbiertos => ojoIzq > 0.7 && ojoDer > 0.7;
  bool get ojosCerrados => ojoIzq < 0.3 && ojoDer < 0.3;
}

class CaraService {
  static const double umbral = 0.9;

  final FlutterSecureStorage _almacen = const FlutterSecureStorage();
  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );
  Interpreter? _modelo;

  Future<void> iniciar() async {
    _modelo = await Interpreter.fromAsset('assets/mobilefacenet.tflite');
  }

  // Devuelve null si no hay exactamente una cara en la foto
  Future<Rostro?> analizar(String ruta) async {
    final original = img.decodeImage(await File(ruta).readAsBytes());
    if (original == null) return null;

    // Enderezar la foto para que las coordenadas coincidan
    final foto = img.bakeOrientation(original);
    await File(ruta).writeAsBytes(img.encodeJpg(foto));

    final caras = await _detector.processImage(InputImage.fromFilePath(ruta));
    await File(ruta).delete();
    if (caras.length != 1) return null;

    final cara = caras.first;
    final caja = cara.boundingBox;
    final x = max(0, caja.left.round());
    final y = max(0, caja.top.round());
    final recorte = img.copyCrop(
      foto,
      x: x,
      y: y,
      width: min(foto.width - x, caja.width.round()),
      height: min(foto.height - y, caja.height.round()),
    );
    final chica = img.copyResize(recorte, width: 112, height: 112);

    final entrada = [
      List.generate(
        112,
        (f) => List.generate(112, (c) {
          final p = chica.getPixel(c, f);
          return [(p.r - 128) / 128, (p.g - 128) / 128, (p.b - 128) / 128];
        }),
      ),
    ];
    final salida = [List<double>.filled(192, 0)];
    _modelo!.run(entrada, salida);

    // Normalizar el vector
    final largo = sqrt(salida[0].fold<double>(0, (s, v) => s + v * v));
    final vector = salida[0].map((v) => v / largo).toList();

    return Rostro(
      vector,
      cara.leftEyeOpenProbability ?? 0.5,
      cara.rightEyeOpenProbability ?? 0.5,
    );
  }

  // Base de datos: nombre -> varias muestras de la cara
  Future<Map<String, dynamic>> _leer() async {
    final texto = await _almacen.read(key: 'caras');
    return texto == null ? {} : jsonDecode(texto) as Map<String, dynamic>;
  }

  // Máximo 3 personas
  Future<bool> guardar(String nombre, List<List<double>> muestras) async {
    final caras = await _leer();
    if (!caras.containsKey(nombre) && caras.length >= 3) return false;
    caras[nombre] = muestras;
    await _almacen.write(key: 'caras', value: jsonEncode(caras));
    return true;
  }

  Future<void> borrarTodo() => _almacen.delete(key: 'caras');

  // Devuelve el nombre de la persona, o null si no está autorizada
  Future<String?> reconocer(List<double> vector) async {
    final caras = await _leer();
    String? mejor;
    double menor = double.infinity;

    caras.forEach((nombre, muestras) {
      for (final muestra in muestras as List) {
        double suma = 0;
        for (int i = 0; i < vector.length; i++) {
          final d = vector[i] - (muestra[i] as num);
          suma += d * d;
        }
        if (sqrt(suma) < menor) {
          menor = sqrt(suma);
          mejor = nombre;
        }
      }
    });

    print('Cara más parecida: $mejor, distancia: $menor');
    return menor < umbral ? mejor : null;
  }

  void dispose() {
    _detector.close();
    _modelo?.close();
  }
}
