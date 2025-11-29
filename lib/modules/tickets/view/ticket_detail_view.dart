import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_funcionario_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_funcionario_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_create_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/core/services/ticket_service.dart';
import 'package:central_chamados_fatec/data/models/ticket_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';

class TicketDetailView extends StatefulWidget {
  final String ticketId; // Recebe o ID do ticket

  const TicketDetailView({super.key, required this.ticketId});

  @override
  State<TicketDetailView> createState() => _TicketDetailViewState();
}

class _TicketDetailViewState extends State<TicketDetailView> {
  late Future<TicketModel> ticket;
  late Future<String> machineIdentifier; // Variável para armazenar o identificador da máquina
  bool isCancelErrorVisible = false; // Flag para controlar a exibição da mensagem de erro

  int _selectedIndex = 2; // "Chamados" selecionado por padrão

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
        // Inicializa o machineIdentifier com o identificador da máquina
        machineIdentifier = _resolveMachineIdentificador(ticket.machineId ?? ''); 
        return ticket;
      } else {
        throw Exception('Chamado não encontrado');
      }
    } catch (e) {
      throw Exception('Erro ao carregar o chamado: $e');
    }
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
          'Detalhes do Chamado',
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

          // Controla a visibilidade da mensagem de erro
          isCancelErrorVisible = ticketData.status != 'Em aberto';

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Exibindo o Identificador da Máquina com FutureBuilder
                  FutureBuilder<String>( 
                    future: machineIdentifier,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Text('Identificador da Máquina: Carregando...');
                      }

                      if (snapshot.hasError) {
                        return Text('Identificador da Máquina: Erro ao carregar');
                      }

                      return Text(
                        'Identificador da Máquina: ${snapshot.data ?? 'Não disponível'}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                  const SizedBox(height: 10),

                  // Agora a descrição do problema está aqui no lugar do identificador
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
                  Text('Data de Criação: ${ticketData.criadoEm.toString()}'),
                  const SizedBox(height: 20),

                  // Exibindo os comentários
                  if (ticketData.comentarios.isNotEmpty) ...[
                    Text('Comentários:'),
                    ListView.builder(
                      shrinkWrap: true,
                      itemCount: ticketData.comentarios.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(ticketData.comentarios[index].comentario),
                          subtitle: Text(ticketData.comentarios[index].data.toString())
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Botão para cancelar o chamado
                  ElevatedButton(
                    onPressed: ticketData.status == 'Em aberto' 
                        ? () async {
                            await TicketService().cancelTicket(ticketData.ticketId); // Chama o método para cancelar o chamado
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Chamado cancelado com sucesso!')),
                            );
                            Navigator.pop(context); // Volta para a tela anterior
                          }
                        : null,  // Desabilita o botão se o status não for "Em aberto"
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kRed,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Cancelar Chamado', style: TextStyle(fontSize: 16)),
                  ),
                  // Mensagem de erro quando o status não for "Em aberto"
                  if (isCancelErrorVisible)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'Somente chamados com o status "Em aberto" podem ser cancelados.',
                        style: TextStyle(color: Colors.red, fontSize: 14),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: _kRed,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 0:
            Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DashboardFuncionarioView()),
              );
              break;
            case 1:
            Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HomeFuncionarioView()),
              );
              break;
            case 2:
            Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => TicketCreateView()),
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
            icon: Icon(Icons.add_box),
            label: 'Abrir Chamado',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Chamados',
          ),
        ],
      ),
    );
  }
}
