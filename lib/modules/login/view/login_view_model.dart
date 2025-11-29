import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:central_chamados_fatec/data/models/user_model.dart';
import 'package:central_chamados_fatec/core/services/session_service.dart';

class LoginViewModel extends ChangeNotifier {
  final _auth = FirebaseAuth.instance;
  final _google = GoogleSignIn();
  final _db = FirebaseFirestore.instance;

  bool isLoading = false;
  UserModel? user;

  Future<void> loginFuncionarioComGoogle() async {
    isLoading = true;
    notifyListeners();
    try {
      UserCredential cred;
      if (kIsWeb) {
        cred = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        final gUser = await _google.signIn();
        if (gUser == null) {
          isLoading = false;
          notifyListeners();
          return;
        }
        final gAuth = await gUser.authentication;
        cred = await _auth.signInWithCredential(
          GoogleAuthProvider.credential(
            accessToken: gAuth.accessToken,
            idToken: gAuth.idToken,
          ),
        );
      }

      final u = cred.user;
      if (u == null) throw Exception('Falha de autenticação.');

      final ref = _db.collection('users').doc(u.uid);
      final snap = await ref.get();

      if (!snap.exists) {
        await ref.set({
          'googleId': u.uid,
          'nome': u.displayName ?? 'Usuário',
          'email': u.email ?? '',
          'tipoUsuario': 'Funcionario',
          'criadoEm': FieldValue.serverTimestamp(),
          'atualizadoEm': FieldValue.serverTimestamp(),
        });

        user = UserModel(
          userId: u.uid,
          googleId: u.uid,
          nome: u.displayName ?? 'Usuário',
          email: u.email ?? '',
          tipoUsuario: 'Funcionario',
          criadoEm: DateTime.now(),
          atualizadoEm: DateTime.now(),
        );
      } else {
        final fresh = await ref.get() as DocumentSnapshot<Map<String, dynamic>>;
        user = UserModel.fromFirestoreMap(fresh.id, fresh.data()!);
        await ref.update({'atualizadoEm': FieldValue.serverTimestamp()});
      }

      await SessionService.saveUserSession(
        userId: user!.userId,
        tipoUsuario: user!.tipoUsuario,
        nome: user!.nome,
        email: user!.email,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loginSuporteEmailSenha(String email, String senha) async {
    isLoading = true;
    notifyListeners();
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email, password: senha);
      final u = cred.user;
      if (u == null) throw Exception('Falha de autenticação.');

      final ref = _db.collection('users').doc(u.uid);
      final snap = await ref.get();

      if (!snap.exists) {
        await ref.set({
          'googleId': null,
          'nome': u.displayName ?? email.split('@').first,
          'email': email,
          'tipoUsuario': 'SuporteTI',
          'criadoEm': FieldValue.serverTimestamp(),
          'atualizadoEm': FieldValue.serverTimestamp(),
        });

        user = UserModel(
          userId: u.uid,
          googleId: null,
          nome: u.displayName ?? email.split('@').first,
          email: email,
          tipoUsuario: 'SuporteTI',
          criadoEm: DateTime.now(),
          atualizadoEm: DateTime.now(),
        );
      } else {
        final current = snap.data() as Map<String, dynamic>;
        final needsFix = (current['tipoUsuario'] as String?) != 'SuporteTI';

        await ref.update({
          if (needsFix) 'tipoUsuario': 'SuporteTI',
          'atualizadoEm': FieldValue.serverTimestamp(),
        });

        final fresh = await ref.get() as DocumentSnapshot<Map<String, dynamic>>;
        user = UserModel.fromFirestoreMap(fresh.id, fresh.data()!);
      }

      await SessionService.saveUserSession(
        userId: user!.userId,
        tipoUsuario: user!.tipoUsuario,
        nome: user!.nome,
        email: user!.email,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> enviarResetSenha(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> logout() async {
    try {
      // 1. Desloga o usuário no Firebase
      await _auth.signOut();

      // 2. Se não for na web, faz o logout do Google também
      if (!kIsWeb) {
        await _google.signOut(); // Considerando que _google é a instância do GoogleSignIn
      }

      // 3. Limpa a sessão
      await SessionService.clearSession(); // Limpeza de quaisquer dados ou sessão armazenados

      // 4. Reseta o usuário na aplicação
      user = null;

      // 5. Notifica que o estado foi alterado
      notifyListeners();
    } catch (e) {
      print("Erro ao fazer logout: $e");
    }
  }

  Future<void> carregarSessao() async {
    final s = await SessionService.getUserSession();
    if (s == null) return;
    try {
      final snap = await _db.collection('users').doc(s['userId']!).get()
          as DocumentSnapshot<Map<String, dynamic>>;
      if (snap.exists && snap.data() != null) {
        user = UserModel.fromFirestoreMap(snap.id, snap.data()!);
      } else {
        user = UserModel(
          userId: s['userId']!,
          googleId: s['userId']!,
          nome: s['nome']!,
          email: s['email']!,
          tipoUsuario: s['tipoUsuario']!,
          criadoEm: DateTime.now(),
          atualizadoEm: DateTime.now(),
        );
      }
    } catch (_) {
      user = UserModel(
        userId: s['userId']!,
        googleId: s['userId']!,
        nome: s['nome']!,
        email: s['email']!,
        tipoUsuario: s['tipoUsuario']!,
        criadoEm: DateTime.now(),
        atualizadoEm: DateTime.now(),
      );
    }
    notifyListeners();
  }

  bool get estaLogado => user != null;
}
