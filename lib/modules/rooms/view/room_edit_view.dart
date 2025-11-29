import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/data/models/room_model.dart';
import 'package:central_chamados_fatec/core/services/room_service.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';

class RoomEditView extends StatefulWidget {
  final RoomModel? room;
  const RoomEditView({super.key, this.room});

  @override
  _RoomEditViewState createState() => _RoomEditViewState();
}

class _RoomEditViewState extends State<RoomEditView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nomeController;
  late TextEditingController _descricaoController;
  late TextEditingController _linhasController;
  late TextEditingController _colunasController;
  int _selectedIndex = 4;  // Salas é o item selecionado por padrão

  @override
  void initState() {
    super.initState();
    // Inicializando os controladores com valores existentes ou com string vazia.
    _nomeController = TextEditingController(text: widget.room?.nome ?? '');
    _descricaoController = TextEditingController(text: widget.room?.descricao ?? '');
    _linhasController = TextEditingController(text: widget.room?.linhas.toString() ?? '');
    _colunasController = TextEditingController(text: widget.room?.colunas.toString() ?? '');
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _linhasController.dispose();
    _colunasController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await Provider.of<LoginViewModel>(context, listen: false).logout();
    if (context.mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kRed,  // Cor vermelha no AppBar
        centerTitle: true,  // Título centralizado
        title: Text(
          widget.room == null ? 'Adicionar Sala' : 'Editar Sala',
          style: const TextStyle(color: Colors.white),  // Cor do texto branca
        ),
        iconTheme: const IconThemeData(color: Colors.white),  // Ícones brancos
        actionsIconTheme: const IconThemeData(color: Colors.white), // Ícones de ações brancos
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: _logout,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Campo Nome da Sala
              TextFormField(
                controller: _nomeController,
                decoration: InputDecoration(
                  labelText: 'Nome da Sala',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Campo obrigatório';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              // Campo Descrição
              TextFormField(
                controller: _descricaoController,
                decoration: InputDecoration(
                  labelText: 'Descrição',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Campo obrigatório';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              // Campo Linhas
              TextFormField(
                controller: _linhasController,
                decoration: InputDecoration(
                  labelText: 'Número de Linhas',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Campo obrigatório';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              // Campo Colunas
              TextFormField(
                controller: _colunasController,
                decoration: InputDecoration(
                  labelText: 'Número de Colunas',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Campo obrigatório';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Botão para salvar a sala
              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    // Criar ou atualizar o RoomModel com as informações do formulário
                    final room = RoomModel(
                      roomId: widget.room?.roomId ?? '',  // Deixe o roomId em branco para novas salas
                      nome: _nomeController.text,  // Nome fornecido pelo usuário
                      descricao: _descricaoController.text,
                      linhas: int.parse(_linhasController.text),
                      colunas: int.parse(_colunasController.text),
                      mapaSala: '', // Esse campo será tratado posteriormente
                      criadoEm: DateTime.now(),
                      atualizadoEm: DateTime.now(),
                    );

                    // Se a sala já existe, atualiza; senão, cria uma nova sala
                    if (widget.room == null) {
                      await RoomService().addRoom(room); // Adicionar nova sala
                    } else {
                      await RoomService().updateRoom(room); // Atualizar sala existente
                    }

                    // Voltar para a tela anterior após salvar
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),  // Bordas arredondadas
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(widget.room == null ? 'Adicionar Sala' : 'Salvar Alterações'),
              ),
            ],
          ),
        ),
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
