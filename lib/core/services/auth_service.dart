import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Defina o Client ID aqui
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: '5583122210897-cf0j2nspq1sj98mhkv0g5i44ak0tccq8.apps.googleusercontent.com',
  );
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 🔹 Login com conta Google (Web ou Mobile)
  Future<UserModel?> loginWithGoogle() async {
    try {
      // Etapa 1: autenticação Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // usuário cancelou

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );

      // Etapa 2: autentica no Firebase
      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;
      if (user == null) return null;

      // Etapa 3: cria ou atualiza doc no Firestore
      final userRef = _firestore.collection('users').doc(user.uid);
      final doc = await userRef.get();

      if (!doc.exists) {
        // cria doc com timestamps do servidor
        await userRef.set({
          'googleId': user.uid,
          'nome': user.displayName ?? 'Sem nome',
          'email': user.email ?? '',
          'tipoUsuario': 'Funcionario',
          'criadoEm': FieldValue.serverTimestamp(),
          'atualizadoEm': FieldValue.serverTimestamp(),
        });

        return UserModel(
          userId: user.uid,
          googleId: user.uid,
          nome: user.displayName ?? 'Sem nome',
          email: user.email ?? '',
          tipoUsuario: 'Funcionario',
          criadoEm: DateTime.now(),
          atualizadoEm: DateTime.now(),
        );
      } else {
        // atualiza data e retorna modelo
        await userRef.update({'atualizadoEm': FieldValue.serverTimestamp()});
        final data = (await userRef.get()).data() as Map<String, dynamic>;
        return UserModel.fromFirestoreMap(user.uid, data);
      }
    } catch (e) {
      print('Erro no login com Google: $e');
      rethrow;
    }
  }

  /// 🔹 Logout completo
  Future<void> logout() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      print('Erro ao deslogar: $e');
    }
  }

  /// 🔹 Usuário Firebase atual
  User? get currentUser => _auth.currentUser;
}
