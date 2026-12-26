import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../services/cara_service.dart';

// Con nombre: registra esa persona. Sin nombre: verifica.
// Devuelve true si todo salió bien.
class CaraScreen extends StatefulWidget {
  const CaraScreen({super.key, this.nombre});

  final String? nombre;

  @override
  State<CaraScreen> createState() => _CaraScreenState();
}

class _CaraScreenState extends State<CaraScreen> {
  final CaraService caras = CaraService();
  CameraController? camara;
  String texto = 'Cargando...';
  bool listo = false;
  bool ocupado = false;

  @override
  void initState() {
    super.initState();
    iniciar();
  }

  Future<void> iniciar() async {
    try {
      await caras.iniciar();
      final lista = await availableCameras();
      final frontal = lista.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => lista.first,
      );
      final control = CameraController(
        frontal,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await control.initialize();
      if (!mounted) {
        await control.dispose();
        return;
      }
      setState(() {
        camara = control;
        listo = true;
        texto = 'Mira a la cámara con los ojos abiertos';
      });
    } catch (e) {
      avisar('Error: $e');
    }
  }

  void avisar(String mensaje) {
    if (mounted) setState(() => texto = mensaje);
  }

  Future<Rostro?> foto() async {
    final archivo = await camara!.takePicture();
    return caras.analizar(archivo.path);
  }

  Future<void> empezar() async {
    setState(() => ocupado = true);
    try {
      if (widget.nombre == null) {
        await verificar();
      } else {
        await registrar();
      }
    } catch (e) {
      avisar('Error: $e');
    }
    if (mounted) setState(() => ocupado = false);
  }

  Future<void> registrar() async {
    final muestras = <List<double>>[];
    for (int i = 1; i <= 3; i++) {
      avisar('Foto $i de 3: mira a la cámara');
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      final r = await foto();
      if (r == null || !r.ojosAbiertos) {
        avisar('No se vio bien la cara. Intenta de nuevo');
        return;
      }
      muestras.add(r.vector);
    }
    final guardado = await caras.guardar(widget.nombre!, muestras);
    if (!mounted) return;
    if (guardado) {
      Navigator.pop(context, true);
    } else {
      avisar('Ya hay 3 personas registradas');
    }
  }

  Future<void> verificar() async {
    avisar('Ojos ABIERTOS...');
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    final abierto = await foto();
    if (abierto == null || !abierto.ojosAbiertos) {
      avisar('No se vio bien la cara. Intenta de nuevo');
      return;
    }
    final persona = await caras.reconocer(abierto.vector);
    if (persona == null) {
      avisar('❌ Persona no autorizada');
      return;
    }

    // Prueba de vida: parpadeo
    avisar('Ahora CIERRA los ojos y espera');
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final cerrado = await foto();
    if (cerrado == null ||
        !cerrado.ojosCerrados ||
        await caras.reconocer(cerrado.vector) != persona) {
      avisar('Falló la prueba de parpadeo');
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    camara?.dispose();
    caras.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reconocimiento facial')),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: camara == null
                  ? const CircularProgressIndicator()
                  : CameraPreview(camara!),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(texto, style: const TextStyle(fontSize: 18)),
          ),
          ElevatedButton(
            onPressed: listo && !ocupado ? empezar : null,
            child: const Text('EMPEZAR'),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
