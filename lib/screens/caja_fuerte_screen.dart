import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_classic_serial/flutter_bluetooth_classic.dart';
import '../services/bluetooth_service.dart';
import '../services/biometric_service.dart';
import '../services/llave_service.dart';
import 'cara_screen.dart';
import '../services/cara_service.dart';
import '../widgets/estado_caja.dart';

class CajaFuerteScreen extends StatefulWidget {
  const CajaFuerteScreen({super.key});

  @override
  State<CajaFuerteScreen> createState() =>
      _CajaFuerteScreenState();
}

class _CajaFuerteScreenState
    extends State<CajaFuerteScreen> {

  // ==========================
  // SERVICIOS
  // ==========================

  final BluetoothService bluetoothService =
  BluetoothService();

  final BiometricService biometricService =
  BiometricService();

  final LlaveService llaveService = LlaveService();

  // ==========================
  // VARIABLES
  // ==========================

  List<BluetoothDevice> dispositivos = [];

  BluetoothDevice? dispositivoSeleccionado;

  bool bluetoothActivo = false;
  bool conectado = false;
  bool cajaAbierta = false;

  bool registrado = false;
  bool ocupado = false;

  // Orden esperando el reto del ESP32
  String? ordenPendiente;

  @override
  void initState() {
    super.initState();

    iniciarBluetooth();
    cargarRegistro();

    bluetoothService.escucharConexion(
          (estado) {
        if (!mounted) return;

        setState(() {
          conectado = estado;
        });
      },
    );

    bluetoothService.escucharDatos(
      recibirDatos,
    );
  }

  // ==========================
  // INICIAR BLUETOOTH
  // ==========================

  Future<void> iniciarBluetooth() async {
    final activo =
    await bluetoothService.verificarBluetooth();

    if (!mounted) return;

    setState(() {
      bluetoothActivo = activo;
    });

    if (activo) {
      buscarDispositivos();
    }
  }

  // ==========================
  // BUSCAR
  // ==========================

  Future<void> buscarDispositivos() async {
    final lista =
    await bluetoothService.buscarDispositivos();

    if (!mounted) return;

    setState(() {
      dispositivos = lista;
      dispositivoSeleccionado =
          bluetoothService.dispositivoSeleccionado;
    });

    if (lista.isEmpty) {
      mostrarMensaje(
        'No hay dispositivos emparejados',
      );
    }
  }

  // ==========================
  // CONECTAR
  // ==========================

  Future<void> conectar() async {
    if (dispositivoSeleccionado == null) {
      mostrarMensaje(
        'Selecciona primero el ESP32',
      );
      return;
    }

    bluetoothService.dispositivoSeleccionado =
        dispositivoSeleccionado;

    final resultado =
    await bluetoothService.conectar();

    if (!mounted) return;

    setState(() {
      conectado = resultado;
    });

    if (resultado) {
      mostrarMensaje(
        'ESP32 conectado',
      );
      // Pide el estado actual de la caja
      await bluetoothService.enviar('HOLA');
    } else {
      mostrarMensaje(
        'No se pudo conectar',
      );
    }
  }

  // ==========================
  // REGISTRO DEL TELÉFONO
  // ==========================

  Future<void> cargarRegistro() async {
    final valor = await llaveService.estaRegistrado();
    if (!mounted) return;
    setState(() => registrado = valor);
  }

  Future<void> registrarTelefono() async {
    final usuarioCtrl = TextEditingController();
    final claveCtrl = TextEditingController();

    final aceptar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Registrar teléfono'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: usuarioCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Usuario (1, 2 o 3)',
              ),
            ),
            TextField(
              controller: claveCtrl,
              obscureText: true,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Clave secreta',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('GUARDAR'),
          ),
        ],
      ),
    );

    if (aceptar != true) return;

    final usuario = int.tryParse(usuarioCtrl.text.trim());
    final clave = claveCtrl.text.trim().toLowerCase();

    if (usuario == null || usuario < 1 || usuario > 3 || clave.length != 20) {
      mostrarMensaje('Datos inválidos');
      return;
    }

    await llaveService.registrar(usuario, clave);
    await cargarRegistro();
    mostrarMensaje('Teléfono guardado');
  }

  // ==========================
  // REGISTRO DE CARAS
  // ==========================

  // Código para registrar o borrar caras. ¡CÁMBIALO!
  static const String codigoAdmin = '9999';

  Future<void> registrarCara() async {
    final codigoCtrl = TextEditingController();
    final nombreCtrl = TextEditingController();

    final accion = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Caras autorizadas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codigoCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Código de administrador',
              ),
            ),
            TextField(
              controller: nombreCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre de la persona',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'borrar'),
            child: const Text('BORRAR TODAS'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'registrar'),
            child: const Text('REGISTRAR'),
          ),
        ],
      ),
    );

    if (accion == null || !mounted) return;

    if (codigoCtrl.text != codigoAdmin) {
      mostrarMensaje('Código incorrecto');
      return;
    }

    if (accion == 'borrar') {
      final servicio = CaraService();
      await servicio.borrarTodo();
      servicio.dispose();
      mostrarMensaje('Caras borradas');
      return;
    }

    final nombre = nombreCtrl.text.trim();
    if (nombre.isEmpty) {
      mostrarMensaje('Escribe un nombre');
      return;
    }

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CaraScreen(nombre: nombre)),
    );
    if (ok == true) mostrarMensaje('Cara guardada');
  }

  // ==========================
  // ABRIR / CERRAR
  // ==========================

  Future<void> ejecutarOrden(String orden, {bool conCara = false}) async {
    if (ocupado) return;

    if (!conectado) {
      mostrarMensaje('Primero conecta el ESP32');
      return;
    }
    if (!registrado) {
      mostrarMensaje('Este teléfono no está registrado');
      return;
    }

    setState(() => ocupado = true);

    // 1. Verificar a la persona: cara o huella
    String resultado;
    if (conCara) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const CaraScreen()),
      );
      resultado = ok == true ? 'OK' : 'Cara no verificada';
    } else {
      resultado = await biometricService.verificarHuella();
    }
    if (!mounted) return;

    if (resultado != 'OK') {
      setState(() => ocupado = false);
      mostrarMensaje('❌ $resultado');
      return;
    }

    // 2. Pedir el reto; la respuesta llega a recibirDatos
    ordenPendiente = orden;
    final enviado = await bluetoothService.enviar('HOLA');

    if (enviado) {
      // Si el ESP32 no contesta, se cancela
      await Future.delayed(const Duration(seconds: 5));
    }
    if (!mounted) return;

    if (!enviado || ordenPendiente != null) {
      mostrarMensaje('El ESP32 no respondió');
    }
    ordenPendiente = null;
    setState(() => ocupado = false);
  }

  // ==========================
  // RECIBIR ESP32
  // ==========================

  Future<void> recibirDatos(String recibido) async {
    if (!mounted) return;

    if (recibido.startsWith('NONCE:')) {
      final orden = ordenPendiente;
      if (orden == null) return;
      ordenPendiente = null;

      final respuesta = await llaveService.crearRespuesta(
        recibido.substring(6),
        orden,
      );
      if (respuesta != null) {
        await bluetoothService.enviar(respuesta);
      }
    } else if (recibido == 'CAJA_ABIERTA') {
      setState(() => cajaAbierta = true);
    } else if (recibido == 'CAJA_CERRADA') {
      setState(() => cajaAbierta = false);
    } else if (recibido == 'DENEGADO') {
      mostrarMensaje('❌ Acceso denegado');
    }
  }

  // ==========================
  // MENSAJE
  // ==========================

  void mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(mensaje),
      ),
    );
  }

  // ==========================
  // LIBERAR
  // ==========================

  @override
  void dispose() {
    bluetoothService.dispose();
    super.dispose();
  }

  // ==========================
  // INTERFAZ
  // ==========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🔐 Caja Fuerte',
        ),
        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [

            // ==========================
            // ESTADO
            // ==========================

            EstadoCaja(
              cajaAbierta: cajaAbierta,
              conectado: conectado,
            ),

            const SizedBox(height: 20),

            // ==========================
            // BUSCAR
            // ==========================

            ElevatedButton.icon(
              onPressed: buscarDispositivos,
              icon: const Icon(
                Icons.bluetooth_searching,
              ),
              label: const Text(
                'BUSCAR ESP32',
              ),
            ),

            const SizedBox(height: 10),

            // ==========================
            // DROPDOWN
            // ==========================

            if (dispositivos.isNotEmpty)
              DropdownButton<BluetoothDevice>(
                hint: const Text(
                  'Selecciona el ESP32',
                ),
                value: dispositivoSeleccionado,
                isExpanded: true,

                items: dispositivos.map(
                      (BluetoothDevice dispositivo) {
                    return DropdownMenuItem<
                        BluetoothDevice>(
                      value: dispositivo,
                      child: Text(
                        dispositivo.name ??
                            dispositivo.address,
                      ),
                    );
                  },
                ).toList(),

                onChanged:
                    (BluetoothDevice? dispositivo) {
                  setState(() {
                    dispositivoSeleccionado =
                        dispositivo;
                  });
                },
              ),

            const SizedBox(height: 10),

            // ==========================
            // CONECTAR
            // ==========================

            ElevatedButton.icon(
              onPressed: conectar,
              icon: const Icon(Icons.link),
              label: const Text(
                'CONECTAR',
              ),
            ),

            const SizedBox(height: 25),

            const Divider(),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: ocupado ? null : () => ejecutarOrden('ABRIR'),
                icon: const Icon(Icons.fingerprint),
                label: const Text('ABRIR CAJA'),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: ocupado ? null : () => ejecutarOrden('CERRAR'),
                icon: const Icon(Icons.lock),
                label: const Text('CERRAR CAJA'),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: ocupado
                    ? null
                    : () => ejecutarOrden('ABRIR', conCara: true),
                icon: const Icon(Icons.face),
                label: const Text('ABRIR CON CARA'),
              ),
            ),

            const SizedBox(height: 25),

            TextButton.icon(
              onPressed: registrarCara,
              icon: const Icon(Icons.person_add),
              label: const Text('REGISTRAR CARAS'),
            ),

            TextButton.icon(
              onPressed: registrarTelefono,
              icon: const Icon(Icons.key),
              label: Text(
                registrado ? 'CAMBIAR CLAVE' : 'REGISTRAR TELÉFONO',
              ),
            ),
          ],
        ),
      ),
    );
  }
}