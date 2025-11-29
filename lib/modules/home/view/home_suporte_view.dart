import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_detail_suporte_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:flutter/scheduler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeSuporteView extends StatefulWidget {
  const HomeSuporteView({super.key});

  @override
  State<HomeSuporteView> createState() => _HomeSuporteViewState();
}

class _HomeSuporteViewState extends State<HomeSuporteView> {
  int _selectedIndex = 2; // Chamados
  String selectedFilter = 'Em aberto';
  
  static const Color _kRed = Color(0xFFB71C1C);
  static const Color _kRedBright = Color(0xFFD32F2F);
  static const double _kRadius = 14;

  // Mapeia rótulo -> valor salvo no Firestore
  String _statusKeyFor(String uiLabel) {
    switch (uiLabel) {
      case 'Em aberto':
        return 'Em aberto';
      case 'Em andamento': // botão "Processo"
        return 'Em andamento';
      case 'Concluído':
        return 'Concluído';
      default:
        return 'Em aberto';
    }
  }

  bool verificarAcesso(BuildContext context) {
    final loginVM = Provider.of<LoginViewModel>(context);
    final tipoUsuario = loginVM.user?.tipoUsuario;
    if (tipoUsuario != 'SuporteTI') {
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

  String _fmtDate(dynamic value) {
    DateTime? dt;
    if (value is Timestamp) {
      dt = value.toDate();
    } else if (value is DateTime) {
      dt = value;
    } else if (value is String) {
      try { dt = DateTime.parse(value); } catch (_) {}
    }
    if (dt == null) return '-';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  DateTime? _toDate(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  Query _queryForStatus(String statusValue) {
    return FirebaseFirestore.instance
        .collection('tickets')
        .where('status', isEqualTo: statusValue);
  }

  // Função para buscar o "identificador" da máquina associado ao ticket
  Future<String> _resolveMachineIdentificador(String machineId) async {
    try {
      final machineDoc = await FirebaseFirestore.instance
          .collection('machines')
          .doc(machineId)
          .get();

      final identifier = (machineDoc.data()?['identificador'] as String?)?.trim();
      return identifier ?? 'Identificador não encontrado';
    } catch (e) {
      print('Erro ao buscar identificador no Firestore: $e');
      return 'Erro ao carregar identificador';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!verificarAcesso(context)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final statusValue = _statusKeyFor(selectedFilter);
    final stream = _queryForStatus(statusValue).snapshots();

    return Scaffold(
    appBar: AppBar(
      backgroundColor: _kRed,  // Cor de fundo vermelha
      centerTitle: true,  // Título centralizado
      title: Text(
        'Gestão de Chamados',  // O nome que você deseja no título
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
  body: Column(
    children: [
      // Filtros 
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Wrap(
          spacing: 10, // Ajuste do espaçamento entre os chips
          children: [
            for (final f in const ['Em aberto', 'Em andamento', 'Concluído'])
              ChoiceChip(
                label: Text(f),
                selected: selectedFilter == f,
                onSelected: (v) {
                  if (!v) return;
                  setState(() => selectedFilter = f);
                  // A ação de selecionar o filtro
                },
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selectedFilter == f ? Colors.white : Colors.black87,
                ),
                selectedColor: f == 'Em aberto' 
                    ? _kRed
                    : f == 'Em andamento'
                        ? const Color.fromARGB(255, 255, 152, 0)
                        : const Color(0xFF4CAF50), // Cor variada conforme a label
                backgroundColor: Colors.black.withOpacity(0.05),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selectedFilter == f ? _kRed : Colors.black12,
                    width: 1.2,
                  ),
                ),
              ),
          ],
        ),
      ),
          // Lista de Chamados
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              key: ValueKey(statusValue), // força troca de stream ao mudar filtro
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Erro ao carregar chamados: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('Nenhum chamado encontrado para este filtro.'));
                }

                final items = docs.map((d) {
                  final map = d.data() as Map<String, dynamic>;
                  map['__id'] = d.id;
                  return map;
                }).toList();

                items.sort((a, b) {
                  final da = _toDate(a['criadoEm']);
                  final db = _toDate(b['criadoEm']);
                  if (da == null && db == null) return 0;
                  if (da == null) return 1;
                  if (db == null) return -1;
                  return db.compareTo(da); // Ordenação por data de criação DESC
                });

                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final data = items[index];
                    final ticketId = (data['ticketId'] ?? data['__id']).toString();
                    final descricao = (data['descricaoProblema'] ?? '').toString();
                    final problemaPadrao = (data['problemaPadrao'] ?? '').toString();
                    final prioridade = (data['prioridade'] ?? '').toString();
                    final status = (data['status'] ?? '').toString();
                    final criadoEm = data['criadoEm'];
                    final machineId = data['machineId']; // Obter o machineId para consulta

                    return _ticketCard(
                      ticketId: ticketId,
                      descricao: descricao.isNotEmpty ? descricao : problemaPadrao,
                      prioridade: prioridade.isEmpty ? '-' : prioridade,
                      status: status,
                      criadoEm: criadoEm,
                      machineId: machineId,  // Passando o machineId
                    );
                  },
                );
              },
            ),
          ),
        ],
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

  Widget _ticketCard({
    required String ticketId,
    required String descricao,
    required String prioridade,
    required String status,
    required dynamic criadoEm,
    required String machineId,
  }) {
    return FutureBuilder<String>(
      future: _resolveMachineIdentificador(machineId), // Aqui chamamos a função que resolve o identificador
      builder: (context, snap) {
        final machine = snap.data ?? 'Carregando...'; // Exibe 'Carregando...' até que o identificador seja recuperado

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TicketDetailSuporteView(ticketId: ticketId),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _colorForStatus(status),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              machine,  // Exibe o identificador da máquina
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            Text(
                              'Prioridade: $prioridade',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black.withOpacity(0.6),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          descricao,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.black.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _statusChip(status),
                            const SizedBox(width: 10),
                            Spacer(),
                            Text(
                              'Abertura: ${_fmtDate(criadoEm)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: const Color.fromARGB(255, 142, 13, 13).withOpacity(0.6),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward, color: Colors.black),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _statusChip(String status) {
    Color color = _colorForStatus(status);
    return Chip(
      label: Text(
        status,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  Color _colorForStatus(String status) {
    switch (status) {
      case 'Em aberto':
        return const Color.fromARGB(255, 170, 17, 17);
      case 'Em andamento':
        return  const Color(0xFFFF9800);
      case 'Concluído':
        return const Color(0xFF4CAF50);
      case 'Cancelado':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}