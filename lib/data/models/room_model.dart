import 'package:cloud_firestore/cloud_firestore.dart';

class RoomModel {
  final String roomId; // ID do documento no Firestore
  final String nome;
  final String descricao;
  final int linhas;
  final int colunas;
  final String mapaSala;
  final DateTime criadoEm;
  final DateTime atualizadoEm;

  RoomModel({
    required this.roomId,
    required this.nome,
    required this.descricao,
    required this.linhas,
    required this.colunas,
    required this.mapaSala,
    required this.criadoEm,
    required this.atualizadoEm,
  });

  RoomModel copyWith({
    String? roomId,
    String? nome,
    String? descricao,
    int? linhas,
    int? colunas,
    String? mapaSala,
    DateTime? criadoEm,
    DateTime? atualizadoEm,
  }) {
    return RoomModel(
      roomId: roomId ?? this.roomId,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      linhas: linhas ?? this.linhas,
      colunas: colunas ?? this.colunas,
      mapaSala: mapaSala ?? this.mapaSala,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    );
  }

  /// Map para criar/atualizar no Firestore (timestamps no servidor)
  Map<String, dynamic> toMap() => {
        'nome': nome,
        'descricao': descricao,
        'linhas': linhas,
        'colunas': colunas,
        'mapaSala': mapaSala,
        'criadoEm': FieldValue.serverTimestamp(),
        'atualizadoEm': FieldValue.serverTimestamp(),
      };

  /// Converte campos de data que podem vir como Timestamp/String/null
  static DateTime _dt(dynamic v) {
    if (v == null) return DateTime.fromMillisecondsSinceEpoch(0);
    if (v is Timestamp) return v.toDate();
    if (v is String) return DateTime.parse(v);
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// Constrói a partir de um Map (quando já contém roomId dentro dos dados)
  factory RoomModel.fromMap(Map<String, dynamic> map) {
    return RoomModel(
      roomId: (map['roomId'] as String?) ?? '',
      nome: (map['nome'] as String?) ?? '',
      descricao: (map['descricao'] as String?) ?? '',
      linhas: (map['linhas'] as num?)?.toInt() ?? 0,
      colunas: (map['colunas'] as num?)?.toInt() ?? 0,
      mapaSala: (map['mapaSala'] as String?) ?? '',
      criadoEm: _dt(map['criadoEm']),
      atualizadoEm: _dt(map['atualizadoEm']),
    );
  }

  /// Preferível: injeta o doc.id como roomId
  factory RoomModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return RoomModel(
      roomId: doc.id,
      nome: (data['nome'] as String?) ?? '',
      descricao: (data['descricao'] as String?) ?? '',
      linhas: (data['linhas'] as num?)?.toInt() ?? 0,
      colunas: (data['colunas'] as num?)?.toInt() ?? 0,
      mapaSala: (data['mapaSala'] as String?) ?? '',
      criadoEm: _dt(data['criadoEm']),
      atualizadoEm: _dt(data['atualizadoEm']),
    );
  }
}
