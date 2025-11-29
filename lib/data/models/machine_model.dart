import 'package:cloud_firestore/cloud_firestore.dart';

enum MachineStatus { ativo, inativo, manutencao }

class MachineModel {
  final String machineId;
  final String roomId; // Room ID associado à sala
  final String identificador;
  final String descricao;
  final MachineStatus status;
  final int posX;
  final int posY;
  final String qrCode;  // QR Code
  final DateTime criadoEm;
  final DateTime atualizadoEm;

  MachineModel({
    required this.machineId,
    required this.roomId, // A associação com a sala
    required this.identificador,
    required this.descricao,
    required this.status,
    required this.posX,
    required this.posY,
    required this.qrCode,
    required this.criadoEm,
    required this.atualizadoEm,
  });

  Map<String, dynamic> toMap() => {
        'machineId': machineId,
        'roomId': roomId,  // Agora o roomId é salvo corretamente
        'identificador': identificador,
        'descricao': descricao,
        'status': status.name,
        'posX': posX,
        'posY': posY,
        'qrCode': qrCode,  
        'criadoEm': criadoEm.toIso8601String(),
        'atualizadoEm': atualizadoEm.toIso8601String(),
      };

  factory MachineModel.fromMap(Map<String, dynamic> map) {
    DateTime _dt(dynamic v) =>
        v is Timestamp ? v.toDate() : DateTime.parse(v as String);
    return MachineModel(
      machineId: map['machineId'],
      roomId: map['roomId'], // Corrigindo a conversão para roomId
      identificador: map['identificador'],
      descricao: map['descricao'],
      status: MachineStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => MachineStatus.ativo,
      ),
      posX: map['posX'],
      posY: map['posY'],
      qrCode: map['qrCode'],  // Verificando se o campo qrCode foi mapeado
      criadoEm: _dt(map['criadoEm']),
      atualizadoEm: _dt(map['atualizadoEm']),
    );
  }
}
