import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/core/services/user_service.dart';
import 'package:central_chamados_fatec/data/models/user_model.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';

class UserListView extends StatefulWidget {
  const UserListView({super.key});

  @override
  State<UserListView> createState() => _UserListViewState();
}

class _UserListViewState extends State<UserListView> {
  final _service = UserService();
  int _selectedIndex = 1; // Defina o índice selecionado aqui para a navegação

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kRed,  // Cor vermelha no AppBar
        centerTitle: true,  // Título centralizado
        title: const Text(
          'Usuários do Sistema',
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
      body: StreamBuilder<List<UserModel>>(
        stream: _service.streamAllUsers(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Erro: ${snap.error}'));
          }
          final users = snap.data ?? [];
          if (users.isEmpty) {
            return const Center(child: Text('Nenhum usuário encontrado.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final u = users[i];
              return Card(  // Card para dar sombra e bordas arredondadas
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(u.nome.isNotEmpty ? u.nome[0].toUpperCase() : '?'),
                  ),
                  title: Text(u.nome),
                  subtitle: Text(u.email),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _TipoUsuarioDropdown(
                        value: u.tipoUsuario,
                        onChanged: (novo) async {
                          if (novo == null || novo == u.tipoUsuario) return;
                          await _service.updateTipoUsuario(userId: u.userId, novoTipo: novo);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Tipo atualizado para $novo')),
                            );
                          }
                        },
                      ),
                      IconButton(
                        tooltip: 'Excluir usuário',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Excluir usuário'),
                              content: Text('Confirmar exclusão de "${u.nome}"?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
                              ],
                            ),
                          );
                          if (ok != true) return;
                          await _service.deleteUser(u.userId);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Usuário excluído')),
                            );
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

class _TipoUsuarioDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;
  const _TipoUsuarioDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const itens = ['Funcionario', 'SuporteTI'];
    return DropdownButton<String>(
      value: itens.contains(value) ? value : 'Funcionario',
      items: itens.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
      onChanged: onChanged,
    );
  }
}

const Color _kRed = Color(0xFFB71C1C);  // Cor vermelha
