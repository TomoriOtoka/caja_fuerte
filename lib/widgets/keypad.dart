import 'package:flutter/material.dart';

class Keypad extends StatelessWidget {
  final String contrasena;
  final Function(String) onNumero;
  final VoidCallback onBorrar;

  const Keypad({
    super.key,
    required this.contrasena,
    required this.onNumero,
    required this.onBorrar,
  });

  Widget botonNumero(String numero) {
    return SizedBox(
      width: 75,
      height: 60,
      child: ElevatedButton(
        onPressed: () => onNumero(numero),
        child: Text(
          numero,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ==========================
        // CONTRASEÑA
        // ==========================

        Text(
          contrasena.isEmpty
              ? 'Ingrese contraseña'
              : '• ' * contrasena.length,
          style: const TextStyle(
            fontSize: 25,
            letterSpacing: 5,
          ),
        ),

        const SizedBox(height: 20),

        // ==========================
        // TECLADO
        // ==========================

        Row(
          mainAxisAlignment:
          MainAxisAlignment.spaceEvenly,
          children: [
            botonNumero('1'),
            botonNumero('2'),
            botonNumero('3'),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          mainAxisAlignment:
          MainAxisAlignment.spaceEvenly,
          children: [
            botonNumero('4'),
            botonNumero('5'),
            botonNumero('6'),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          mainAxisAlignment:
          MainAxisAlignment.spaceEvenly,
          children: [
            botonNumero('7'),
            botonNumero('8'),
            botonNumero('9'),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          mainAxisAlignment:
          MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(
              width: 75,
              height: 60,
            ),
            botonNumero('0'),
            SizedBox(
              width: 75,
              height: 60,
              child: ElevatedButton(
                onPressed: onBorrar,
                child: const Icon(
                  Icons.backspace,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}