import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String userId;
  final String? googleId; // uid do Firebase Auth
  final String nome;
  final String email;
  final String tipoUsuario; // 'Funcionario' | 'SuporteTI'
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final String? fcmToken; // Token de notificação

  const UserModel({
    required this.userId,
    this.googleId,
    required this.nome,
    required this.email,
    required this.tipoUsuario,
    required this.criadoEm,
    required this.atualizadoEm,
    this.fcmToken, // Adicionando o token como parâmetro opcional
  });

  factory UserModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return UserModel.fromFirestoreMap(doc.id, data);
  }

  factory UserModel.fromFirestoreMap(String id, Map<String, dynamic> map) {
    DateTime _dt(dynamic v) {
      if (v == null) return DateTime.now();  // Caso o valor seja null, retorna o DateTime atual.
      if (v is Timestamp) return v.toDate();  // Converte Timestamp para DateTime.
      if (v is String) return DateTime.parse(v);  // Converte String para DateTime.
      return DateTime.now();  // Retorna DateTime.now() caso nenhum dos tipos seja compatível.
    }

    return UserModel(
      userId: id,
      googleId: map['googleId'] as String?,
      nome: (map['nome'] as String?) ?? '',  // Caso seja null, retorna string vazia.
      email: (map['email'] as String?) ?? '',  // Caso seja null, retorna string vazia.
      tipoUsuario: (map['tipoUsuario'] as String?) ?? 'Funcionario',  // Default 'Funcionario' se não estiver presente.
      criadoEm: _dt(map['criadoEm']),
      atualizadoEm: _dt(map['atualizadoEm']),
      fcmToken: map['fcmToken'] as String?, // Carrega o token de notificação, se presente.
    );
  }

  Map<String, dynamic> toFirestoreCreate() => {
        'googleId': googleId,
        'nome': nome,
        'email': email,
        'tipoUsuario': tipoUsuario,
        'criadoEm': FieldValue.serverTimestamp(),  // Gera timestamp automaticamente no Firestore.
        'atualizadoEm': FieldValue.serverTimestamp(),  // Gera timestamp automaticamente no Firestore.
        'fcmToken': fcmToken, // Incluindo o token no Firestore
      };

  Map<String, dynamic> toFirestoreUpdate() => {
        'googleId': googleId,
        'nome': nome,
        'email': email,
        'tipoUsuario': tipoUsuario,
        'atualizadoEm': FieldValue.serverTimestamp(),  // Atualiza o timestamp automaticamente.
        'fcmToken': fcmToken, // Atualizando o token no Firestore
      };

  Map<String, dynamic> toLocalMap() => {
        'userId': userId,
        'googleId': googleId,
        'nome': nome,
        'email': email,
        'tipoUsuario': tipoUsuario,
        'criadoEm': criadoEm.toIso8601String(),  // Converte DateTime para String para salvar localmente.
        'atualizadoEm': atualizadoEm.toIso8601String(),  // Converte DateTime para String para salvar localmente.
        'fcmToken': fcmToken, // Adicionando o token no mapeamento local
      };

  factory UserModel.fromLocalMap(Map<String, dynamic> map) => UserModel(
        userId: map['userId'] as String,
        googleId: map['googleId'] as String?,
        nome: (map['nome'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        tipoUsuario: (map['tipoUsuario'] as String?) ?? 'Funcionario',
        criadoEm: DateTime.parse(map['criadoEm'] as String),  // Converte String para DateTime.
        atualizadoEm: DateTime.parse(map['atualizadoEm'] as String),  // Converte String para DateTime.
        fcmToken: map['fcmToken'] as String?, // Carrega o token do mapeamento local
      );
}
