import 'package:local_auth/local_auth.dart';

class BiometricService {
  final LocalAuthentication auth = LocalAuthentication();

  Future<String> verificarHuella() async {
    try {
      final bool soportado =
      await auth.isDeviceSupported();

      if (!soportado) {
        return 'Este teléfono no soporta autenticación biométrica';
      }

      final bool puedeUsar =
      await auth.canCheckBiometrics;

      if (!puedeUsar) {
        return 'No hay biometría disponible';
      }

      final List<BiometricType> tipos =
      await auth.getAvailableBiometrics();

      print('Biometrías disponibles: $tipos');

      if (tipos.isEmpty) {
        return 'No hay huellas registradas en el teléfono';
      }

      final bool autenticado =
      await auth.authenticate(
        localizedReason:
        'Coloca tu huella para acceder a la caja fuerte',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (autenticado) {
        return 'OK';
      }

      return 'Huella no reconocida';
    } catch (e) {
      print('ERROR BIOMETRÍA: $e');
      return 'Error de biometría: $e';
    }
  }
}