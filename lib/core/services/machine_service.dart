import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:central_chamados_fatec/data/models/machine_model.dart';

class MachineService {
  final CollectionReference _machinesRef =
      FirebaseFirestore.instance.collection('machines');

  /// 🔹 Criar uma nova máquina
  Future<void> createMachine({
    required String roomId,  // Garantindo que roomId seja String
    required String identificador,
    required String descricao,
    required MachineStatus status,
    required int posX,
    required int posY,
    required String qrCode,
  }) async {
    // Verifica se a posição já está ocupada na sala específica
    final dup = await _machinesRef
        .where('roomId', isEqualTo: roomId)  // roomId como String
        .where('posX', isEqualTo: posX)
        .where('posY', isEqualTo: posY)
        .limit(1)
        .get();
    if (dup.docs.isNotEmpty) {
      throw Exception('Posição já ocupada');
    }

    final docRef = _machinesRef.doc();
    // Criar QR Code com base na posição e ID da sala
    final qr =
        'ROOM_${roomId.padLeft(2, '0')}_${posX.toString().padLeft(2, '0')}_${posY.toString().padLeft(2, '0')}';

    await docRef.set({
      'machineId': docRef.id,
      'roomId': roomId,  // Garantindo que a máquina está associada à sala correta
      'identificador': identificador,
      'descricao': descricao,
      'status': status.name,
      'posX': posX,
      'posY': posY,
      'qrCode': qr,  // QR Code gerado
      'criadoEm': FieldValue.serverTimestamp(),
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  /// 🔹 Atualizar uma máquina existente
  Future<void> updateMachine(MachineModel machine) async {
    await _machinesRef.doc(machine.machineId).update({
      'roomId': machine.roomId,  // Atualizando a sala
      'identificador': machine.identificador,
      'descricao': machine.descricao,
      'status': machine.status.name,
      'posX': machine.posX,
      'posY': machine.posY,
      'qrCode': machine.qrCode,  // Atualizando o QR Code
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  /// 🔹 Excluir uma máquina
  Future<void> deleteMachine(String machineId) async {
    await _machinesRef.doc(machineId).delete();
  }

  /// 🔹 Obter todas as máquinas associadas a uma sala
  Future<List<MachineModel>> getMachinesByRoom(String roomId) async {  // roomId como String
    final snapshot =
        await _machinesRef.where('roomId', isEqualTo: roomId).get();
    return snapshot.docs
        .map((d) => MachineModel.fromMap(d.data() as Map<String, dynamic>))
        .toList();
  }

  /// 🔹 Obter uma máquina por ID
  Future<MachineModel?> getMachineById(String machineId) async {
    final doc = await _machinesRef.doc(machineId).get();
    if (!doc.exists) return null;
    return MachineModel.fromMap(doc.data() as Map<String, dynamic>);
  }
}
