import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:central_chamados_fatec/data/models/ticket_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TicketService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Adicionar novo chamado
  Future<void> addTicket(TicketModel ticket) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      if (uid.isEmpty) {
        print('Erro ao adicionar chamado: usuário não autenticado.');
        return;
      }
      if (ticket.status.isEmpty) {
        print('Erro: status obrigatório.');
        return;
      }
      if (ticket.roomId.isEmpty) {
        print('Erro: roomId obrigatório.');
        return;
      }

      // Buscar o machineId antes de adicionar o ticket
      final machineId = await getMachineIdForTicket(ticket); // Função para obter o machineId
      if (machineId.isEmpty) {
        print('Erro: machineId não encontrado.');
        return;
      }

      final docRef = _db.collection('tickets').doc();

      // Base do documento
      final data = Map<String, dynamic>.from(ticket.toMap());
      data['ticketId'] = docRef.id;                   // garante id persistido
      data['userId'] = uid;                           // garante UID real do Auth
      data['criadoEm'] = data['criadoEm'] ?? FieldValue.serverTimestamp();
      data['machineId'] = machineId;                  // Adicionando o machineId

      final batch = _db.batch();
      batch.set(docRef, data);
      await batch.commit();
      print('Ticket criado com machineId: $machineId');
    } catch (e) {
      print('Erro ao adicionar chamado: $e');
    }
  }

  // Função para buscar o machineId com base em algum critério (por exemplo, roomId)
  Future<String> getMachineIdForTicket(TicketModel ticket) async {
    try {
      final machineDoc = await FirebaseFirestore.instance
          .collection('machines')
          .where('roomId', isEqualTo: ticket.roomId) // Associando com o roomId
          .limit(1)
          .get();

      if (machineDoc.docs.isNotEmpty) {
        return machineDoc.docs.first.id;  // Retorna o machineId encontrado
      } else {
        throw Exception('Máquina não encontrada');
      }
    } catch (e) {
      print('Erro ao buscar machineId: $e');
      return '';  // Caso não encontre, retorna vazio
    }
  }

  // Todos os chamados (SuporteTI) — agora com o filtro de status correto
  Future<List<TicketModel>> getTicketsForSuporteTI(String selectedFilter) async {
    try {
      Query query = _db.collection('tickets').orderBy('criadoEm', descending: true);

      // Aplica o filtro de status
      if (selectedFilter.isEmpty || selectedFilter == 'Em aberto') {
        query = query.where('status', isEqualTo: 'Em aberto'); // Filtra por "Em aberto" se não houver filtro definido
      } else if (selectedFilter == 'Em atendimento') {
        query = query.where('status', isEqualTo: 'Em atendimento');
      } else if (selectedFilter == 'Resolvido') {
        query = query.where('status', isEqualTo: 'Resolvido');
      }

      // Executa a consulta
      final snap = await query.get();

      // Converte os documentos em objetos TicketModel
      return snap.docs.map((doc) {
        final map = doc.data() as Map<String, dynamic>; // Cast explícito para Map<String, dynamic>
        map['ticketId'] = doc.id; // Adiciona o ticketId manualmente
        return TicketModel.fromMap(map); // Converte os dados para o modelo TicketModel
      }).toList();
    } catch (e) {
      print('Erro ao buscar chamados para SuporteTI: $e');
      return [];
    }
  }

  // Chamados do Funcionário logado — sem índice composto
  Future<List<TicketModel>> getTicketsForFuncionario(String userId, String status) async {
    try {
      final uid = userId.isNotEmpty
          ? userId
          : (FirebaseAuth.instance.currentUser?.uid ?? '');
      if (uid.isEmpty) {
        print('Erro: usuário não autenticado para listar chamados.');
        return [];
      }

      Query query = _db.collection('tickets').where('userId', isEqualTo: uid);
      if (status.isNotEmpty) {
        query = query.where('status', isEqualTo: status);
      }

      // Sem orderBy no servidor para evitar índice composto
      final snap = await query.get();

      final tickets = snap.docs.map((doc) {
        final map = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
        map['ticketId'] = doc.id;
        return TicketModel.fromMap(map);
      }).toList();

      // Ordena em memória por criadoEm desc
      tickets.sort((a, b) {
        final da = a.criadoEm;
        final db = b.criadoEm;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });

      if (tickets.isEmpty) {
        print('Nenhum chamado encontrado para o funcionário.');
      }

      return tickets;
    } catch (e) {
      print('Erro ao buscar chamados para o Funcionário: $e');
      return [];
    }
  }

  // Função para filtros acumulativos
  Future<List<TicketModel>> getFilteredTickets({
    String? funcionario,
    String? sala,
    String? maquina,
    String? status,
    String? problema,
    String? prioridade,
    DateTime? data,
  }) async {
    try {
      // Verifica se Data e Status estão ambos selecionados, o que não é permitido
      if ((status != null && status.isNotEmpty) && (data != null)) {
        print('Erro: Não é permitido filtrar por Status e Data ao mesmo tempo.');
        return [];  // Retorna uma lista vazia para indicar erro
      }

      Query query = _db.collection('tickets').orderBy('criadoEm', descending: true);

      // Filtro de Funcionário
      if (funcionario != null && funcionario.isNotEmpty) {
        final userSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('nome', isEqualTo: funcionario)
            .get();

        if (userSnapshot.docs.isNotEmpty) {
          String userId = userSnapshot.docs.first.id; // Obtém o userId do funcionário
          query = query.where('userId', isEqualTo: userId); // Filtra pelo userId
        }
      }

      // Filtro de Sala
      if (sala != null && sala.isNotEmpty) {
        query = query.where('roomId', isEqualTo: sala);
      }

      // Filtro de Máquina
      if (maquina != null && maquina.isNotEmpty) {
        query = query.where('machineId', isEqualTo: maquina);
      }

      // Filtro de Status
      if (status != null && status.isNotEmpty) {
        query = query.where('status', isEqualTo: status);
      }

      // Filtro de Problema
      if (problema != null && problema.isNotEmpty) {
        query = query.where('problemaPadrao', isEqualTo: problema);
      }

      // Filtro de Prioridade
      if (prioridade != null && prioridade.isNotEmpty) {
        query = query.where('prioridade', isEqualTo: prioridade);
      }

      // Filtro de Data - Comparando apenas o dia específico
      if (data != null) {
        // início e fim do dia
        DateTime startOfDay = DateTime(data.year, data.month, data.day);
        DateTime endOfDay = DateTime(data.year, data.month, data.day, 23, 59, 59);

        query = query.where('criadoEm', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay));
        query = query.where('criadoEm', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
      }


      // Executa a consulta
      final snap = await query.get();

      // Converte os documentos em objetos TicketModel
      return snap.docs.map((doc) {
        final map = doc.data() as Map<String, dynamic>; // Cast explícito para Map<String, dynamic>
        map['ticketId'] = doc.id; // Adiciona o ticketId manualmente
        return TicketModel.fromMap(map); // Converte os dados para o modelo TicketModel
      }).toList();
    } catch (e) {
      print('Erro ao buscar chamados filtrados: $e');
      return [];
    }
  }

  // Atualizar status
  Future<void> updateTicketStatus(String ticketId, String status) async {
    try {
      await _db.collection('tickets').doc(ticketId).update({
        'status': status,
        'atualizadoEm': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Erro ao atualizar o status do chamado: $e');
    }
  }

  // Cancelar chamado
  Future<void> cancelTicket(String ticketId) async {
    try {
      await _db.collection('tickets').doc(ticketId).update({
        'status': 'Cancelado',
        'atualizadoEm': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Erro ao cancelar o chamado: $e');
    }
  }

  // Adicionar comentário ao ticket
  Future<void> addCommentToTicket(String ticketId, String tipoUsuario, String comentario) async {
    try {
      // Cria um novo comentário
      Comentario novoComentario = Comentario(
        tipoUsuario: tipoUsuario,
        comentario: comentario,
        data: DateTime.now(), // Adiciona a data atual
      );

      // Adiciona o comentário ao ticket no Firestore
      await _db.collection('tickets').doc(ticketId).update({
        'comentarios': FieldValue.arrayUnion([novoComentario.toMap()]), // Adiciona o novo comentário à lista de comentários
      });
    } catch (e) {
      print('Erro ao adicionar comentário ao ticket: $e');
    }
  }

  // Método para contar os chamados por status
  Future<Map<String, int>> getDashboardData() async {
    try {
      // Consultando chamados por status
      final chamadosEmAberto = await _db.collection('tickets')
          .where('status', isEqualTo: 'Em aberto')
          .get();

      final chamadosEmAndamento = await _db.collection('tickets')
          .where('status', isEqualTo: 'Em andamento')
          .get();

      final chamadosConcluido = await _db.collection('tickets')
          .where('status', isEqualTo: 'Concluído')
          .get();

      // Retorna os dados agregados no formato Map<String, int>
      return {
        'Em aberto': chamadosEmAberto.size,
        'Em andamento': chamadosEmAndamento.size,
        'Concluído': chamadosConcluido.size,
        'total': chamadosEmAberto.size + chamadosEmAndamento.size + chamadosConcluido.size,
      };
    } catch (e) {
      print('Erro ao buscar dados do dashboard: $e');
      return {
        'Em aberto': 0,
        'Em andamento': 0,
        'Concluído': 0,
        'total': 0,
      };
    }
  }

  // Método para contar os chamados por status para o funcionário
  Future<Map<String, int>> getFuncionarioDashboardData(String userId) async {
    try {
      // Consultando chamados por status para o funcionário
      final chamadosEmAberto = await _db.collection('tickets')
          .where('status', isEqualTo: 'Em aberto')
          .where('userId', isEqualTo: userId)
          .get();

      final chamadosEmAndamento = await _db.collection('tickets')
          .where('status', isEqualTo: 'Em andamento')
          .where('userId', isEqualTo: userId)
          .get();

      final chamadosConcluido = await _db.collection('tickets')
          .where('status', isEqualTo: 'Concluído')
          .where('userId', isEqualTo: userId)
          .get();

      // Retorna os dados agregados no formato Map<String, int>
      return {
        'Em aberto': chamadosEmAberto.size,
        'Em andamento': chamadosEmAndamento.size,
        'Concluído': chamadosConcluido.size,
        'total': chamadosEmAberto.size + chamadosEmAndamento.size + chamadosConcluido.size,
      };
    } catch (e) {
      print('Erro ao buscar dados do dashboard para o Funcionário: $e');
      return {
        'Em aberto': 0,
        'Em andamento': 0,
        'Concluído': 0,
        'total': 0,
      };
    }
  }
}
