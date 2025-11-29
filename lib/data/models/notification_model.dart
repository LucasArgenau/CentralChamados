import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String notificationId;
  final String userId;
  final String ticketId;
  final String mensagem;
  final String status; // "pendente" ou "lida"
  final DateTime criadoEm; // Timestamp convertido para DateTime no Dart
  final String tipo; // "novo_chamado", "status_alterado", "comentario_adicionado"

  // Construtor
  NotificationModel({
    required this.notificationId,
    required this.userId,
    required this.ticketId,
    required this.mensagem,
    required this.status,
    required this.criadoEm,
    required this.tipo,
  });

  // Método para criar um NotificationModel a partir do Firestore
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;

    // Aqui você cria a lógica para ajustar a mensagem de acordo com o tipo
    String mensagem = '';
    switch (data['tipo']) {
      case 'novo_chamado':
        mensagem = 'Um novo chamado foi realizado!';
        break;
      case 'status_alterado':
        mensagem = 'O status do chamado foi alterado para ${data['status']}!';
        break;
      case 'comentario_adicionado':
        mensagem = data['comentario'] ?? 'Sem comentário';
        break;
      default:
        mensagem = 'Notificação desconhecida';
    }

    return NotificationModel(
      notificationId: doc.id,
      userId: data['userId'] ?? '',
      ticketId: data['ticketId'] ?? '',
      mensagem: mensagem,
      status: data['status'] ?? 'pendente',
      criadoEm: (data['criadoEm'] as Timestamp).toDate(),
      tipo: data['tipo'] ?? '',
    );
  }

  // Método para converter o NotificationModel para um Map para salvar no Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'ticketId': ticketId,
      'mensagem': mensagem,
      'status': status,
      'criadoEm': Timestamp.fromDate(criadoEm),
      'tipo': tipo,
    };
  }
}
