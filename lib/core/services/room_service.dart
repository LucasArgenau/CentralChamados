import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:central_chamados_fatec/data/models/room_model.dart';

class RoomService {
  final CollectionReference<Map<String, dynamic>> _roomsRef =
      FirebaseFirestore.instance.collection('rooms');

  /// Criar uma nova sala
  Future<RoomModel> addRoom(RoomModel room) async {
    final roomRef = _roomsRef.doc(); // Gera automaticamente um ID no Firestore
    try {
      await roomRef.set({
        'nome': room.nome,  // Nome da sala fornecido pelo usuário
        'descricao': room.descricao,
        'linhas': room.linhas,
        'colunas': room.colunas,
        'mapaSala': room.mapaSala,
        'criadoEm': FieldValue.serverTimestamp(),
        'atualizadoEm': FieldValue.serverTimestamp(),
      });

      // Após a criação da sala, atualiza o objeto RoomModel com o roomId gerado
      final updatedRoom = room.copyWith(roomId: roomRef.id);

      print("✅ Sala criada com sucesso: ${updatedRoom.nome} (ID: ${roomRef.id})");
      return updatedRoom;
    } catch (e) {
      print("❌ Erro ao criar sala: $e");
      rethrow;
    }
  }

  /// Atualizar dados da sala
  Future<void> updateRoom(RoomModel room) async {
    try {
      await _roomsRef.doc(room.roomId).update({
        'nome': room.nome,  // Nome da sala atualizado
        'descricao': room.descricao,
        'linhas': room.linhas,
        'colunas': room.colunas,
        'mapaSala': room.mapaSala,
        'atualizadoEm': FieldValue.serverTimestamp(),
      });
      print("✅ Sala atualizada com sucesso: ${room.nome}");
    } catch (e) {
      print("❌ Erro ao atualizar sala (${room.roomId}): $e");
      rethrow;
    }
  }

  /// Excluir uma sala
  Future<void> deleteRoom(String roomId) async {
    try {
      await _roomsRef.doc(roomId).delete();
      print("🗑️ Sala excluída com sucesso: $roomId");
    } catch (e) {
      print("❌ Erro ao excluir sala ($roomId): $e");
      rethrow;
    }
  }

  /// Obter todas as salas
  Future<List<RoomModel>> getAllRooms() async {
    try {
      final snap = await _roomsRef.orderBy('criadoEm', descending: false).get();
      if (snap.docs.isEmpty) {
        print('⚠️ Nenhuma sala encontrada.');
        return [];
      }

      print('📄 ${snap.docs.length} salas encontradas.');

      return snap.docs.map((doc) => RoomModel.fromDoc(doc)).toList();
    } catch (e) {
      print("❌ Erro ao recuperar salas: $e");
      rethrow;
    }
  }

  /// Obter uma sala pelo ID
  Future<RoomModel?> getRoomById(String roomId) async {
    try {
      final doc = await _roomsRef.doc(roomId).get();
      if (!doc.exists) {
        print("⚠️ Sala com id $roomId não encontrada.");
        return null;
      }

      print("📘 Sala encontrada: ${doc.id}");
      return RoomModel.fromDoc(doc);
    } catch (e) {
      print("❌ Erro ao recuperar sala com id $roomId: $e");
      rethrow;
    }
  }

  /// Obter o nome de uma sala pelo ID (somente nome)
  Future<String> getRoomNameByIdSimple(String roomId) async {
    try {
      final doc = await _roomsRef.doc(roomId).get();
      if (!doc.exists) {
        print("⚠️ Sala com id $roomId não encontrada.");
        return 'Sala não encontrada';
      }

      return doc['nome'] ?? 'Nome não disponível';  // Retorna o nome da sala ou um fallback
    } catch (e) {
      print("❌ Erro ao recuperar nome da sala com id $roomId: $e");
      rethrow;
    }
  }

  /// Obter o roomId a partir do nome da sala
  Future<String> getRoomIdByName(String nome) async {
    try {
      final querySnapshot = await _roomsRef
          .where('nome', isEqualTo: nome)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        print("⚠️ Sala com nome $nome não encontrada.");
        return '';  // Retorna vazio caso não encontre a sala
      }

      // Retorna o roomId do primeiro documento encontrado
      return querySnapshot.docs.first.id;
    } catch (e) {
      print("❌ Erro ao recuperar roomId da sala $nome: $e");
      rethrow;
    }
  }

}
