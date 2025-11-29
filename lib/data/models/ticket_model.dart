import 'package:cloud_firestore/cloud_firestore.dart';

class TicketModel {
  final String ticketId;
  final String userId;
  final String roomId;
  final String status;
  final String descricaoProblema;
  final String problemaPadrao;
  final String prioridade;
  final DateTime criadoEm;
  final DateTime? atualizadoEm;
  final DateTime? resolvidoEm;
  final String? machineId;
  final List<Comentario> comentarios; // Campo para armazenar os comentários

  TicketModel({
    required this.ticketId,
    required this.userId,
    required this.roomId,
    required this.status,
    required this.descricaoProblema,
    required this.problemaPadrao,
    required this.prioridade,
    required this.criadoEm,
    this.atualizadoEm,
    this.resolvidoEm,
    this.machineId,
    required this.comentarios, // Inicializa a lista de comentários
  });

  // Método para criar o objeto TicketModel a partir de um Map (geralmente vindo do Firestore)
  factory TicketModel.fromMap(Map<String, dynamic> map) {
    var comentariosList = map['comentarios'] != null
        ? List<Comentario>.from(map['comentarios'].map((c) => Comentario.fromMap(c)))
        : <Comentario>[]; // Se comentários existirem no Map, converte para lista de Comentario

    return TicketModel(
      ticketId: map['ticketId'],
      userId: map['userId'],
      roomId: map['roomId'],
      status: map['status'],
      descricaoProblema: map['descricaoProblema'],
      problemaPadrao: map['problemaPadrao'],
      prioridade: map['prioridade'],
      criadoEm: map['criadoEm'] is Timestamp ? (map['criadoEm'] as Timestamp).toDate() : DateTime.parse(map['criadoEm']),
      atualizadoEm: map['atualizadoEm'] != null 
          ? (map['atualizadoEm'] is Timestamp ? (map['atualizadoEm'] as Timestamp).toDate() : DateTime.parse(map['atualizadoEm'])) 
          : null,
      resolvidoEm: map['resolvidoEm'] != null 
          ? (map['resolvidoEm'] is Timestamp ? (map['resolvidoEm'] as Timestamp).toDate() : DateTime.parse(map['resolvidoEm'])) 
          : null,
      machineId: map['machineId'], // Agora buscando o machineId no mapa
      comentarios: comentariosList, // Carrega os comentários
    );
  }

  // Método para converter o TicketModel em um Map para armazenar no Firestore
  Map<String, dynamic> toMap() {
    return {
      'ticketId': ticketId,
      'userId': userId,
      'roomId': roomId,
      'status': status,
      'descricaoProblema': descricaoProblema,
      'problemaPadrao': problemaPadrao,
      'prioridade': prioridade,
      'criadoEm': FieldValue.serverTimestamp(),  // Usando o Firestore para gerar o timestamp
      'atualizadoEm': atualizadoEm != null ? FieldValue.serverTimestamp() : null,  // Usando serverTimestamp, se não for nulo
      'resolvidoEm': resolvidoEm != null ? FieldValue.serverTimestamp() : null,  // Usando serverTimestamp, se não for nulo
      'machineId': machineId,  // Incluindo machineId no mapa
      'comentarios': FieldValue.arrayUnion(comentarios.map((c) => c.toMap()).toList()), // Adicionando os comentários
    };
  }
}

class Comentario {
  final String tipoUsuario; // Tipo do usuário (ex: SuporteTI, Funcionario)
  final String comentario; // Comentário em si
  final DateTime data; // Data do comentário

  Comentario({
    required this.tipoUsuario,
    required this.comentario,
    required this.data,
  });

  // Método para criar o Comentário a partir de um Map
  factory Comentario.fromMap(Map<String, dynamic> map) {
    return Comentario(
      tipoUsuario: map['tipoUsuario'],
      comentario: map['comentario'],
      data: (map['data'] as Timestamp).toDate(),
    );
  }

  // Método para transformar o Comentário em um Map
  Map<String, dynamic> toMap() {
    return {
      'tipoUsuario': tipoUsuario,
      'comentario': comentario,
      'data': Timestamp.fromDate(data),
    };
  }
}
