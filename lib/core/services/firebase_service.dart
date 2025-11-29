import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class FirebaseService {
  // Inicializa o Firebase, considerando as plataformas Web e Mobile
  static Future<void> initializeFirebase() async {
    if (kIsWeb) {
      // Inicialização para a Web
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "AIzaSyCpHL8-wqI6omNpE32smcbZlM4eRns8q7g",
          authDomain: "central-chamados-fatec.firebaseapp.com",
          projectId: "central-chamados-fatec",
          storageBucket: "central-chamados-fatec.appspot.com",
          messagingSenderId: "558312210897",
          appId: "1:558312210897:web:47d37ab34be53b9cb5a0f0",
          measurementId: "G-GZVTMQKZEB",
        ),
      );
    } else {
      // Inicialização para Android (não precisa de opções no mobile)
      await Firebase.initializeApp();
    }

    debugPrint('✅ Firebase inicializado com sucesso!');
  }

  // Armazena o token FCM no Firestore
  static Future<void> storeTokenInFirestore() async {
    // Obter o usuário autenticado
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Obter o token FCM do dispositivo
      String? token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        // Armazenar ou atualizar o token no Firestore
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'fcmToken': token, // Armazena ou atualiza o token FCM
        }).catchError((e) {
          debugPrint('Erro ao armazenar o token FCM no Firestore: $e');
        });
      }
    }
  }

  // Inicializa os serviços do Firebase e armazena o token FCM no Firestore
  static Future<void> init() async {
    // Chama o método para armazenar o token
    await storeTokenInFirestore();
  }
}
