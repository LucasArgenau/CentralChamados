import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/data/models/ticket_model.dart';
import 'package:central_chamados_fatec/core/services/ticket_service.dart';

class TicketDetailSuporteView extends StatefulWidget {
  final String ticketId;

  const TicketDetailSuporteView({super.key, required this.ticketId});

  @override
  State<TicketDetailSuporteView> createState() => _TicketDetailSuporteViewState();
}

class _TicketDetailSuporteViewState extends State<TicketDetailSuporteView> {
  late Future<TicketModel> ticket;
  int _selectedIndex = 2; // "Chamados" selecionado por padrão
  TextEditingController commentController = TextEditingController();
  String selectedStatus = ''; // Armazenar o status selecionado

  @override
  void initState() {
    super.initState();
    ticket = _fetchTicketDetails(widget.ticketId); // Carrega os dados do ticket
  }

  // Método para buscar os detalhes do chamado no Firestore
  Future<TicketModel> _fetchTicketDetails(String ticketId) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('tickets')
          .doc(ticketId)
          .get();

      if (doc.exists) {
        TicketModel ticket = TicketModel.fromMap(doc.data() as Map<String, dynamic>);
        // Inicializa o selectedStatus com o status do ticket
        selectedStatus = ticket.status;
        return ticket;
      } else {
        throw Exception('Chamado não encontrado');
      }
    } catch (e) {
      throw Exception('Erro ao carregar o chamado: $e');
    }
  }

  // Função para atualizar o status e adicionar comentário
  void _updateTicketStatus(TicketModel ticketData) async {
    if (commentController.text.isNotEmpty) {
      // Adiciona o comentário ao ticket
      await TicketService().addCommentToTicket(ticketData.ticketId, 'SuporteTI', commentController.text); 
    }
    // Atualiza o status do ticket
    await TicketService().updateTicketStatus(ticketData.ticketId, selectedStatus); 
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Chamado atualizado com sucesso!')),
    );
    // Atualiza o ticket novamente após a alteração de status para refletir na interface
    setState(() {
      ticket = _fetchTicketDetails(widget.ticketId); // Atualiza os dados do ticket
    });
  }

  // Função para buscar o "identificador" da máquina associado ao ticket
  Future<String> _resolveMachineIdentificador(String machineId) async {
    try {
      if (machineId.isEmpty) {
        return 'Máquina não encontrada';
      }

      final machineDoc = await FirebaseFirestore.instance
          .collection('machines')
          .doc(machineId)
          .get();

      if (machineDoc.exists) {
        final identifier = (machineDoc.data()?['identificador'] as String?)?.trim();
        return identifier ?? 'Identificador não encontrado';
      } else {
        return 'Máquina não encontrada';
      }
    } catch (e) {
      print('Erro ao buscar identificador no Firestore: $e');
      return 'Erro ao carregar identificador';
    }
  }

  @override
  Widget build(BuildContext context) {
    final loginVM = Provider.of<LoginViewModel>(context);

    // Verificação se o usuário está autenticado
    if (loginVM.user == null) {
      // Caso não esteja autenticado, redireciona para a tela de login
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, '/login');
      });
      return const Center(child: CircularProgressIndicator());
    }

    const Color _kRed = Color(0xFFB71C1C);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kRed,
        centerTitle: true,
        title: const Text(
          'Chamado: #ID', // A ID do ticket será substituída aqui
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<TicketModel>(
        future: ticket,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('Nenhum dado encontrado.'));
          }

          TicketModel ticketData = snapshot.data!;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Descrição do Problema: ${ticketData.descricaoProblema}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text('Problema Padrão: ${ticketData.problemaPadrao}'),
                  const SizedBox(height: 10),
                  Text('Prioridade: ${ticketData.prioridade}'),
                  const SizedBox(height: 10),
                  Text('Status: ${ticketData.status}'),
                  const SizedBox(height: 10),

                  // Exibindo o Identificador da Máquina com FutureBuilder
                  FutureBuilder<String>(
                    future: _resolveMachineIdentificador(ticketData.machineId ?? ''), // Chama a função para buscar o identificador
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Text('Identificador da Máquina: Carregando...');
                      }

                      if (snapshot.hasError) {
                        return Text('Identificador da Máquina: Erro ao carregar');
                      }

                      // Caso tenha sucesso, exibimos o identificador ou uma mensagem de erro caso não tenha
                      return Text('Identificador da Máquina: ${snapshot.data ?? 'Não disponível'}');
                    },
                  ),
                  const SizedBox(height: 10),
                  Text('Data de Criação: ${ticketData.criadoEm.toString()}'),
                  const SizedBox(height: 20),

                  // Exibindo comentários
                  if (ticketData.comentarios.isNotEmpty) ...[
                    Text('Comentários:'),
                    ListView.builder(
                      shrinkWrap: true,
                      itemCount: ticketData.comentarios.length,
                      itemBuilder: (context, index) {
                        Comentario comentario = ticketData.comentarios[index];
                        return ListTile(
                          title: Text(comentario.comentario),
                          subtitle: Text('Feito por: ${comentario.tipoUsuario} em ${comentario.data.toString()}'),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Campo de comentário
                  TextField(
                    controller: commentController,
                    decoration: const InputDecoration(
                      labelText: 'Adicionar comentário',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 4,
                  ),
                  const SizedBox(height: 20),

                  // Dropdown para selecionar o status
                  const Text(
                    'Alterar Status:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  DropdownButton<String>(
                    value: selectedStatus,
                    onChanged: (String? newStatus) {
                      setState(() {
                        selectedStatus = newStatus!; // Atualiza o status selecionado
                      });
                    },
                    items: <String>['Em aberto', 'Em andamento', 'Concluído']
                        .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Botão para atualizar o chamado
                  ElevatedButton(
                    onPressed: () => _updateTicketStatus(ticketData),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kRed,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Atualizar Chamado', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,         // <- deixa tudo sempre visível
        currentIndex: _selectedIndex,
        selectedItemColor: _kRed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 0:
            Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DashboardView()),
              );
              break; // Notificações
            case 1:
              if (Provider.of<LoginViewModel>(context, listen: false)
                      .user
                      ?.tipoUsuario ==
                  'SuporteTI') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const UserListView()),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Você não tem permissão para acessar usuários.'),
                  ),
                );
              }
              break;
            case 2:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HomeSuporteView()),
              );
              break; // Chamados (tela já exibida)
            case 3:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => TicketFiltersView()),
              );
              break; // Histórico
            case 4:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const RoomListView()),
              );
              break;
          }
        },
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.supervised_user_circle_sharp),
            label: 'Usuários',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Chamados',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_edu_sharp),
            label: 'Histórico',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.meeting_room),
            label: 'Salas',
          ),
        ],
      ),
    );
  }
}
