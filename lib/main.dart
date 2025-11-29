import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/core/services/firebase_service.dart';
import 'package:central_chamados_fatec/core/services/session_service.dart';
import 'package:central_chamados_fatec/app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.initializeFirebase();
  await SessionService.init();
  runApp(const CentralChamadosApp());
}
