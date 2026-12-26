import 'package:flutter/material.dart';

class EstadoCaja extends StatelessWidget {
  final bool cajaAbierta;
  final bool conectado;

  const EstadoCaja({
    super.key,
    required this.cajaAbierta,
    required this.conectado,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          cajaAbierta
              ? Icons.lock_open
              : Icons.lock,
          size: 90,
        ),

        const SizedBox(height: 15),

        Text(
          cajaAbierta
              ? 'Caja abierta 🔓'
              : 'Caja cerrada 🔒',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        Text(
          conectado
              ? 'Bluetooth: 🟢 Conectado'
              : 'Bluetooth: 🔴 Desconectado',
          style: const TextStyle(
            fontSize: 17,
          ),
        ),
      ],
    );
  }
}