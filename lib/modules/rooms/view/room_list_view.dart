import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/core/services/room_service.dart';
import 'package:central_chamados_fatec/data/models/room_model.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_edit_view.dart';
import 'package:central_chamados_fatec/modules/machines/view/machine_list_view.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';

class RoomListView extends StatefulWidget {
  const RoomListView({super.key});

  @override
  _RoomListViewState createState() => _RoomListViewState();
}

class _RoomListViewState extends State<RoomListView> {
  late Future<List<RoomModel>> _roomsFuture;
  int _selectedIndex = 4; // Inicializando a variável _selectedIndex, correspondente ao item "Salas"

  @override
  void initState() {
    super.initState();
    _roomsFuture = RoomService().getAllRooms();
  }

  Future<void> _reload() async {
    setState(() {
      _roomsFuture = RoomService().getAllRooms();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kRed,  // Cor vermelha no AppBar
        centerTitle: true,  // Título centralizado
        title: const Text(
          'Gerenciamento de Salas',
          style: TextStyle(color: Colors.white),  // Cor do texto branca
        ),
        iconTheme: const IconThemeData(color: Colors.white),  // Ícones brancos
        actionsIconTheme: const IconThemeData(color: Colors.white), // Ícones de ações brancos
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () async {
              // Realizando o logout do usuário
              await Provider.of<LoginViewModel>(context, listen: false).logout();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<List<RoomModel>>(
        future: _roomsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          final rooms = snapshot.data ?? [];
          if (rooms.isEmpty) {
            return const Center(child: Text('Nenhuma sala cadastrada.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), // Adicionando padding
            itemCount: rooms.length,
            itemBuilder: (context, index) {
              final room = rooms[index];
              return Card(  // Card para dar sombra e bordas arredondadas
                margin: const EdgeInsets.symmetric(vertical: 8),  // Espaçamento vertical entre os cards
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),  // Bordas arredondadas
                ),
                elevation: 4,  // Sombra para dar mais profundidade
                child: GestureDetector(  // Tornando o card inteiro clicável
                  onTap: () {
                    // Navegação para a tela de máquinas ao clicar no card
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MachineListView(
                          roomId: room.roomId, // Passando o roomId diretamente
                        ),
                      ),
                    );
                  },
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),  // Padding interno
                    title: Text(room.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Descrição: ${room.descricao}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RoomEditView(room: room),
                              ),
                            );
                            await _reload();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            // Mostrar caixa de diálogo de confirmação antes de excluir
                            bool? confirm = await showDialog(
                              context: context,
                              builder: (context) {
                                return AlertDialog(
                                  title: const Text('Confirmar Exclusão'),
                                  content: Text('Você tem certeza que deseja excluir a sala "${room.nome}"?'),
                                  actions: <Widget>[
                                    TextButton(
                                      child: const Text('Cancelar'),
                                      onPressed: () {
                                        Navigator.of(context).pop(false);
                                      },
                                    ),
                                    TextButton(
                                      child: const Text('Confirmar'),
                                      onPressed: () {
                                        Navigator.of(context).pop(true);
                                      },
                                    ),
                                  ],
                                );
                              },
                            );

                            if (confirm ?? false) {
                              // Exclui a sala após confirmação
                              await RoomService().deleteRoom(room.roomId);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Sala excluída com sucesso.')),
                                );
                              }
                              await _reload();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navega para a RoomEditView sem passar uma sala, para criar uma nova
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RoomEditView(room: null),  // Passando null para criar nova sala
            ),
          );
        },
        child: const Icon(
          Icons.add,
          color: Colors.white,
        ),
        backgroundColor: _kRed, // Cor vermelha do botão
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

const Color _kRed = Color(0xFFB71C1C);  // Cor vermelha
