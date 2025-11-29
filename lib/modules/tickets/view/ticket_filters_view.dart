import 'package:central_chamados_fatec/core/services/ticket_service.dart';
import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/data/models/ticket_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';  // Para formatar e validar a data

class TicketFiltersView extends StatefulWidget {
  @override
  _TicketFiltersViewState createState() => _TicketFiltersViewState();
}

class _TicketFiltersViewState extends State<TicketFiltersView> {
  String? selectedFuncionario;
  String? selectedSala;
  String? selectedMaquina;
  String? selectedStatus;
  String? selectedProblema;
  String? selectedPrioridade;
  DateTime? selectedData;  // Data selecionada pelo usuário

  List<TicketModel> filteredTickets = [];
  List<String> funcionarios = [];
  List<String> salas = [];
  List<String> maquinas = [];
  final TicketService ticketService = TicketService();

  int _selectedIndex = 3; 

  static const Color _kRed = Color(0xFFB71C1C);
  static const Color _kRedBright = Color(0xFFD32F2F);
  static const double _kRadius = 14;

  // Controla a visibilidade dos filtros
  bool _filtersVisible = false; // Filtros começam ocultos

  @override
  void initState() {
    super.initState();
    _loadFuncionarios();
    _loadSalas();
    _loadMaquinas();
    _loadTickets();
  }

  // Função para carregar os tickets com filtros
  Future<void> _loadTickets() async {
    Query query = FirebaseFirestore.instance.collection('tickets');

    // Adiciona filtros adicionais conforme selecionado
    if (selectedFuncionario != null && selectedFuncionario!.isNotEmpty) {
      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('nome', isEqualTo: selectedFuncionario)
          .get();

      if (userSnapshot.docs.isNotEmpty) {
        String userId = userSnapshot.docs.first.id;
        query = query.where('userId', isEqualTo: userId);
      }
    }

    // Filtro por Sala
    if (selectedSala != null && selectedSala!.isNotEmpty) {
      // Busca o roomId com base no nome da sala
      final roomSnapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .where('nome', isEqualTo: selectedSala)
          .get();

      if (roomSnapshot.docs.isNotEmpty) {
        String roomId = roomSnapshot.docs.first.id; // Obtém o roomId da sala
        query = query.where('roomId', isEqualTo: roomId); // Filtra os tickets pela sala
      }
    }

    // Filtro por Máquina
    if (selectedMaquina != null && selectedMaquina!.isNotEmpty) {
      // Busca o machineId com base no identificador da máquina
      final machineSnapshot = await FirebaseFirestore.instance
          .collection('machines')
          .where('identificador', isEqualTo: selectedMaquina)
          .get();

      if (machineSnapshot.docs.isNotEmpty) {
        String machineId = machineSnapshot.docs.first.id; // Obtém o machineId com base no identificador
        query = query.where('machineId', isEqualTo: machineId); // Filtra os tickets pela máquina
      }
    }

    // Filtro por Problema Padrão
    if (selectedProblema != null && selectedProblema!.isNotEmpty) {
      query = query.where('problemaPadrao', isEqualTo: selectedProblema);
    }

    // Filtro por Prioridade
    if (selectedPrioridade != null && selectedPrioridade!.isNotEmpty) {
      query = query.where('prioridade', isEqualTo: selectedPrioridade);
    }

    // Filtro de data, aplicando apenas se selectedData não for nulo
    if (selectedData != null) {
      DateTime startOfDay = DateTime(selectedData!.year, selectedData!.month, selectedData!.day);
      DateTime endOfDay = DateTime(selectedData!.year, selectedData!.month, selectedData!.day, 23, 59, 59);

      query = query.where('criadoEm', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay));
      query = query.where('criadoEm', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
    }

    // Executa a consulta no Firestore
    final snapshot = await query.get();

    setState(() {
      filteredTickets = snapshot.docs
          .map((doc) => TicketModel.fromMap(doc.data() as Map<String, dynamic>)) // Usando o método fromMap
          .toList();
    });
  }

  // Função para carregar lista de funcionários
  Future<void> _loadFuncionarios() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('users').get();
      funcionarios = snapshot.docs.map((doc) => doc['nome'] as String).toList();
      setState(() {});
    } catch (e) {
      print("Erro ao carregar funcionários: $e");
    }
  }

  // Carregar lista de salas
  Future<void> _loadSalas() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('rooms').get();
      salas = snapshot.docs.map((doc) => doc['nome'] as String).toList();
      setState(() {});
    } catch (e) {
      print("Erro ao carregar salas: $e");
    }
  }

  // Carregar lista de máquinas
  Future<void> _loadMaquinas() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('machines').get();
      maquinas = snapshot.docs.map((doc) => doc['identificador'] as String).toList();
      setState(() {});
    } catch (e) {
      print("Erro ao carregar máquinas: $e");
    }
  }

  // Função para aplicar os filtros
  void _applyFilters() {
    _loadTickets();
  }

  // Função para formatar a data
  String formatDate(DateTime? date) {
    if (date == null) return "Nenhuma data selecionada";
    return DateFormat('dd/MM/yyyy').format(date);
  }

  // Função para alternar a visibilidade dos filtros
  void _toggleFiltersVisibility() {
    setState(() {
      _filtersVisible = !_filtersVisible;
    });
  }

  // Função para mostrar o DatePicker
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedData ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      locale: Locale('pt', 'BR'),  // Definindo o local para o Brasil
    );

    if (picked != null && picked != selectedData) {
      setState(() {
        selectedData = picked;
      });
      _applyFilters();  // Aplica o filtro quando a data for escolhida
    }
  }

    Future<String> _resolveMachineIdentificador(String machineId) async {
    try {
      final machineDoc = await FirebaseFirestore.instance
          .collection('machines')
          .doc(machineId)  // Usando o machineId para buscar o documento da máquina
          .get();

      final identifier = (machineDoc.data()?['identificador'] as String?)?.trim();
      return identifier ?? 'Identificador não encontrado';
    } catch (e) {
      print('Erro ao buscar identificador no Firestore: $e');
      return 'Erro ao carregar identificador';
    }
  }

  // Função para substituir o filtro e limpar o item anterior
  void _setActiveFilter(String filter, String? newValue) {
    setState(() {
      // Limpar o filtro anterior
      if (filter == 'Funcionario') {
        selectedFuncionario = newValue;
        selectedSala = null;  // Limpa os outros filtros
        selectedMaquina = null;
        selectedProblema = null;
        selectedPrioridade = null;
        selectedStatus = null; // Limpa status quando altera a categoria
        selectedData = null;   // Limpa data quando altera a categoria
      } else if (filter == 'Sala') {
        selectedSala = newValue;
        selectedFuncionario = null;  // Limpa os outros filtros
        selectedMaquina = null;
        selectedProblema = null;
        selectedPrioridade = null;
        selectedStatus = null;
        selectedData = null;
      } else if (filter == 'Maquina') {
        selectedMaquina = newValue;
        selectedFuncionario = null;  // Limpa os outros filtros
        selectedSala = null;
        selectedProblema = null;
        selectedPrioridade = null;
        selectedStatus = null;
        selectedData = null;
      } else if (filter == 'Problema') {
        selectedProblema = newValue;
        selectedFuncionario = null;  // Limpa os outros filtros
        selectedSala = null;
        selectedMaquina = null;
        selectedPrioridade = null;
        selectedStatus = null;
        selectedData = null;
      } else if (filter == 'Prioridade') {
        selectedPrioridade = newValue;
        selectedFuncionario = null;  // Limpa os outros filtros
        selectedSala = null;
        selectedMaquina = null;
        selectedProblema = null;
        selectedStatus = null;
        selectedData = null;
      }
    });

    _applyFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
    appBar: AppBar(
      backgroundColor: _kRed,  // Cor de fundo vermelha
      centerTitle: true,  // Título centralizado
      title: Text(
        'Filtros de Chamados',  // O nome que você deseja no título
        style: const TextStyle(color: Colors.white),  // Cor do texto branca
      ),
      iconTheme: const IconThemeData(color: Colors.white),  // Ícones brancos
      actionsIconTheme: const IconThemeData(color: Colors.white), // Ícones de ações brancos
      actions: [
        IconButton(
          icon: const Icon(Icons.logout),  // Ícone de logout
          onPressed: () async {
            await Provider.of<LoginViewModel>(context, listen: false).logout();
            if (context.mounted) {
              Navigator.pushReplacementNamed(context, '/login');
            }
          },
        ),
      ],
    ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            // Botão para mostrar/ocultar filtros
            ElevatedButton(
              onPressed: _toggleFiltersVisibility,
              child: Text(_filtersVisible ? "Ocultar Filtros" : "Mostrar Filtros"),
            ),

            // Painel de Filtros com visibilidade dinâmica
            AnimatedContainer(
              duration: Duration(milliseconds: 300),
              height: _filtersVisible ? 450 : 0,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Filtros organizados em duas seções
                    _buildFilterSection("Funcionário", funcionarios, selectedFuncionario, (value) {
                      _setActiveFilter('Funcionario', value);
                    }),
                    _buildFilterSection("Sala", salas, selectedSala, (value) {
                      _setActiveFilter('Sala', value);
                    }),
                    _buildFilterSection("Máquina", maquinas, selectedMaquina, (value) {
                      _setActiveFilter('Maquina', value);
                    }),
                    _buildFilterSection("Problema Padrão", [
                      'Não está atualizado!', 'Não liga!', 'Não projeta!', 'Sem internet!',
                      'Precisa de manutenção!', 'Não sei definir.', 'Outros.'
                    ], selectedProblema, (value) {
                      _setActiveFilter('Problema', value);
                    }),
                    _buildFilterSection("Prioridade", ['Urgente', 'Normal'], selectedPrioridade, (value) {
                      _setActiveFilter('Prioridade', value);
                    }),

                    // Filtro de Status com estilo visual interessante
                    _buildFilterSection("Status", ['Concluído', 'Em andamento', 'Em aberto'], selectedStatus, (value) {
                      _setActiveFilter('Status', value);
                    }),

                    // Filtro de Data com DatePicker
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: ElevatedButton(
                        onPressed: () => _selectDate(context),  // Abre o DatePicker
                        child: Text("Escolher Data: ${formatDate(selectedData)}"),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            // Exibição dos chamados filtrados
            Expanded(
              child: ListView.builder(
                itemCount: filteredTickets.length,
                itemBuilder: (context, index) {
                  TicketModel ticket = filteredTickets[index];
                  return Card(
                    child: ListTile(
                      title: FutureBuilder<String>(
                        future: _resolveMachineIdentificador(ticket.machineId ?? ''), // Obtém o identificador da máquina
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return Text("Carregando...");
                          } else if (snapshot.hasError) {
                            return Text("Erro ao carregar identificador");
                          } else {
                            return Text("${snapshot.data} - ${ticket.problemaPadrao}"); // Exibe o identificador e o problema
                          }
                        },
                      ),
                      subtitle: Text('Status: ${ticket.status}'),
                      trailing: Text(ticket.criadoEm != null ? formatDate(ticket.criadoEm) : "Sem data"),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          '/ticket_detail_suporte_view', 
                          arguments: ticket.ticketId,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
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

  // Função para construir cada seção de filtro
  Widget _buildFilterSection(String title, List<String> options, String? selectedValue, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Card(
            margin: EdgeInsets.only(top: 8),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: DropdownButton<String>(
                value: selectedValue,
                isExpanded: true,
                hint: Text("Selecione $title"),
                items: options.map((String value) {
                  return DropdownMenuItem<String>(value: value, child: Text(value));
                }).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),            
    );
  }
}
