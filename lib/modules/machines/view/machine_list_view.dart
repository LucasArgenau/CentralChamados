import 'package:central_chamados_fatec/core/services/room_service.dart';
import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/core/services/machine_service.dart';
import 'package:central_chamados_fatec/data/models/machine_model.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:flutter/scheduler.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_qr_print_view.dart';
import 'package:central_chamados_fatec/modules/machines/view/machine_edit_view.dart';

class MachineListView extends StatefulWidget {
  final String roomId; // ✅ String

  const MachineListView({super.key, required this.roomId});

  @override
  _MachineListViewState createState() => _MachineListViewState();
}

class _MachineListViewState extends State<MachineListView> {
  int _selectedIndex = 4; // Inicia com a tela de Máquinas (Chamados)

  late Future<List<MachineModel>> _machinesFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _machinesFuture = MachineService().getMachinesByRoom(widget.roomId); // ✅ String
    setState(() {});
  }

  // Função para verificar o tipo de usuário
  bool verificarAcesso(BuildContext context) {
    final loginVM = Provider.of<LoginViewModel>(context);
    final tipoUsuario = loginVM.user?.tipoUsuario;

    if (tipoUsuario != 'SuporteTI' && tipoUsuario != 'Funcionario') {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Você não tem permissão para acessar essa funcionalidade.')),

        );
        Navigator.pushReplacementNamed(context, '/login');
      });
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!verificarAcesso(context)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kRed,  // Cor vermelha no AppBar
        centerTitle: true,  // Título centralizado
          title: FutureBuilder<String>(
            future: RoomService().getRoomNameByIdSimple(widget.roomId),  // Novo método
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const CircularProgressIndicator();  // Exibe um loading enquanto carrega
              }
              if (snapshot.hasError) {
                return Text('Erro: ${snapshot.error}');  // Exibe um erro caso a requisição falhe
              }
              final roomName = snapshot.data ?? 'Sala desconhecida';  // Valor padrão caso não encontre o nome
              return Text(
                'Máquinas da Sala $roomName',  // Exibe o nome da sala
                style: const TextStyle(color: Colors.white),  // Mantém a cor do texto branca
              );
            },
          ),
        iconTheme: const IconThemeData(color: Colors.white),  // Ícones brancos
        actionsIconTheme: const IconThemeData(color: Colors.white), // Ícones de ações brancos
        actions: [
          IconButton(
            tooltip: 'Imprimir QR Codes (todas)',
            icon: const Icon(Icons.print),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RoomQrPrintView(roomId: widget.roomId), // ✅ String
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MachineEditView(roomId: widget.roomId), // ✅ String
            ),
          );
          _reload();
        },
        backgroundColor: _kRed,  // Cor vermelha no botão de ação flutuante
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<MachineModel>>(
        future: _machinesFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Erro: ${snap.error}'));
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('Nenhuma máquina cadastrada.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12), // Espaçamento nas laterais
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final m = items[i];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),  // Espaçamento vertical entre os cards
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),  // Bordas arredondadas nos cards
                ),
                elevation: 4,  // Sombra para dar profundidade
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),  // Padding interno
                  title: Text(m.identificador, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Pos: ${m.posX}-${m.posY}  •  Status: ${m.status.name}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Imprimir QR desta máquina',
                        icon: const Icon(Icons.qr_code_2),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RoomQrPrintView(
                                roomId: widget.roomId, // ✅ String
                                onlyMachineIds: [m.machineId],
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MachineEditView(roomId: widget.roomId, machine: m), // ✅ String
                            ),
                          );
                          _reload();
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: const Text('Excluir Máquina'),
                                content: const Text('Tem certeza que deseja excluir esta máquina?'),
                                actions: <Widget>[
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(false),
                                    child: const Text('Cancelar'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(true),
                                    child: const Text('Excluir'),
                                  ),
                                ],
                              );
                            },
                          );

                          if (confirm == true) {
                            await MachineService().deleteMachine(m.machineId);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Máquina excluída.')),
                              );
                            }
                            _reload();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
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

const Color _kRed = Color(0xFFB71C1C);  // Cor vermelha
