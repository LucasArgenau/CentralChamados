import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:central_chamados_fatec/data/models/user_model.dart';

class UserService {
  final CollectionReference<Map<String, dynamic>> _usersRef =
      FirebaseFirestore.instance.collection('users');

  /// Stream de todos usuários (ordenado por criadoEm quando existir)
  Stream<List<UserModel>> streamAllUsers() {
    final q = _usersRef.orderBy('criadoEm', descending: false);
    return q.snapshots().map(
      (snap) => snap.docs.map((d) => UserModel.fromFirestoreMap(d.id, d.data())).toList(),
    );
  }

  Future<List<UserModel>> getAllUsers() async {
    final snap = await _usersRef.orderBy('criadoEm', descending: false).get();
    return snap.docs.map((d) => UserModel.fromFirestoreMap(d.id, d.data())).toList();
  }

  Future<void> updateTipoUsuario({
    required String userId,
    required String novoTipo, // 'Funcionario' | 'SuporteTI'
  }) async {
    await _usersRef.doc(userId).update({
      'tipoUsuario': novoTipo,
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteUser(String userId) async {
    await _usersRef.doc(userId).delete();
  }
}
