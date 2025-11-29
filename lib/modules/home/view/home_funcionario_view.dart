import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_funcionario_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_detail_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/core/services/ticket_service.dart';
import 'package:central_chamados_fatec/data/models/ticket_model.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_create_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeFuncionarioView extends StatefulWidget {
  const HomeFuncionarioView({super.key});

  @override
  State<HomeFuncionarioView> createState() => _HomeFuncionarioViewState();
}

class _HomeFuncionarioViewState extends State<HomeFuncionarioView> {
  int _selectedIndex = 2; // "Chamados"
  String selectedFilter = 'Em aberto';
  List<TicketModel> filteredTickets = [];
  final TicketService _ticketService = TicketService();

  bool _loading = false;
  String? _error;

  // Paleta Fatec
  static const Color _kRed = Color(0xFFB71C1C);
  static const Color _kRedBright = Color(0xFFD32F2F);
  static const Color _kOrange = Color(0xFFFF9800); // Laranja para "Em andamento"
  static const Color _kGreen = Color(0xFF4CAF50); // Verde para "Concluído"
  static const double _kRadius = 14;

  // Função que formata a data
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

  // Coleção de máquinas (ajuste se necessário)
  static const String _machinesCollection = 'machines';

  // Cache machineId -> identificador
  final Map<String, String> _machineNameCache = {};

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    final loginVM = Provider.of<LoginViewModel>(context, listen: false);
    if (loginVM.user == null) {
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final tickets = await _ticketService.getTicketsForFuncionario(uid, selectedFilter);
      if (!mounted) return;
      setState(() {
        filteredTickets = tickets;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Falha ao carregar chamados.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _navigateToCreateTicket() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TicketCreateView()),
    ).then((_) => _loadTickets());
  }

  // Tenta pegar o identificador diretamente do ticket, se existir.
  String? _candidateIdentificadorFromTicket(TicketModel t) {
    try {
      final d = t as dynamic;
      final candidates = [
        d.machineIdentificador,
        d.identificadorMaquina,
        d.identificador, // já cobre quando o ticket guarda o mesmo nome do MachineModel
        d.maquinaIdentificador,
        d.machineLabel,
      ];
      for (final c in candidates) {
        if (c is String && c.trim().isNotEmpty) return c.trim();
      }
    } catch (_) {}
    return null;
  }

  // Extrai machineId do ticket.
  String? _machineIdFromTicket(TicketModel t) {
    try {
      final d = t as dynamic;
      final candidates = [d.machineId, d.maquinaId, d.deviceId, d.equipId];
      for (final c in candidates) {
        if (c is String && c.trim().isNotEmpty) return c.trim();
      }
    } catch (_) {}
    return null;
  }

  // Resolve identificador: Ticket -> Cache -> Firestore(machines/<id>.identificador)
  Future<String> _resolveMachineIdentificador(TicketModel t) async {
    final fromTicket = _candidateIdentificadorFromTicket(t);
    if (fromTicket != null) {
      print('Identificador encontrado diretamente no ticket: $fromTicket');
      return fromTicket;
    }

    final ticketId = t.ticketId;  // O ticketId que é usado para buscar a máquina.
    if (ticketId == null) return 'Identificador não encontrado'; // Retorna se não tiver ticketId

    // Buscar o machineId associado ao ticketId
    try {
      final doc = await FirebaseFirestore.instance
          .collection('tickets') // Supondo que o 'tickets' seja a coleção
          .doc(ticketId)
          .get();
      
      final machineId = doc.data()?['machineId'];  // Supondo que o ticket tenha um campo machineId
      if (machineId != null) {
        print('MachineId encontrado: $machineId');
        
        // Consulta o identificador da máquina
        final machineDoc = await FirebaseFirestore.instance
            .collection('machines')
            .doc(machineId)
            .get();
        
        final identifier = (machineDoc.data()?['identificador'] as String?)?.trim();
        if (identifier != null && identifier.isNotEmpty) {
          return identifier;  // Retorna o identificador da máquina
        }
      }
    } catch (e) {
      print('Erro ao buscar identificador no Firestore: $e');
    }

    // Caso o identificador não seja encontrado, retorna uma string padrão ou o ticketId
    return ticketId;
  }

  // Chip de status com as cores alteradas
  Widget _statusChip(String status) {
    Color color = _colorForStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 12,
          color: color,
        ),
      ),
    );
  }

  // Função que determina a cor do status
  Color _colorForStatus(String status) {
    switch (status) {
      case 'Em aberto':
        return _kRed;
      case 'Em andamento':
        return _kOrange;
      case 'Concluído':
        return _kGreen;
      default:
        return Colors.grey;
    }
  }

  Widget _ticketCard(TicketModel ticket) {
    return FutureBuilder<String>(
      future: _resolveMachineIdentificador(ticket),
      builder: (context, snap) {
        final machine = snap.data ?? 'Carregando...';

        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TicketDetailView(ticketId: ticket.ticketId),
              ),
            ).then((_) => _loadTickets());
          },
          borderRadius: BorderRadius.circular(_kRadius),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_kRadius),
              border: Border.all(color: _kRed.withOpacity(0.20), width: 1),
              boxShadow: [
                BoxShadow(
                  color: _kRed.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias, // respeita o raio ao desenhar a barra
            child: Stack(
              children: [
                // Barra vertical ocupando toda a altura interna do card
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 6,
                    decoration: BoxDecoration(
                      color: _colorForStatus(ticket.status), // Cor de status dinâmica
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),

                // Conteúdo com recuo para não sobrepor a barra (6 + 12 = 18)
                Padding(
                  padding: const EdgeInsets.only(left: 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Título: identificador da máquina
                            Text(
                              machine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 4), // Espaçamento entre os textos
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween, // Alinha os textos nas extremidades
                              children: [
                                Text(
                                  ticket.problemaPadrao, // Exibindo o problema padrão à esquerda
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.black.withOpacity(0.75),
                                  ),
                                ),
                                Text(
                                  ticket.descricaoProblema, // Exibindo descrição do problema à direita
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.black.withOpacity(0.75),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _statusChip(ticket.status),
                                const SizedBox(width: 10),
                                Spacer(),
                                Text(
                                   _fmtDate(ticket.criadoEm),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.black.withOpacity(0.55),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right, color: Colors.black54),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loginVM = Provider.of<LoginViewModel>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kRed,
        centerTitle: true,
        title: Text(
          'Chamados - ${loginVM.user?.nome ?? 'Funcionário'}',
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actionsIconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await loginVM.logout();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          )
        ],
      ),
      body: Column(
        children: [
          // Filtros
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Wrap(
              spacing: 10,
              children: [
                for (final f in const ['Em aberto', 'Em andamento', 'Concluído'])
                  ChoiceChip(
                    label: Text(f),
                    selected: selectedFilter == f,
                    onSelected: (v) {
                      if (!v) return;
                      setState(() => selectedFilter = f);
                      _loadTickets();
                    },
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selectedFilter == f ? Colors.white : Colors.black87,
                    ),
                    selectedColor: _colorForStatus(f),  // Cor dinâmica do filtro
                    backgroundColor: Colors.black.withOpacity(0.05),
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: selectedFilter == f ? _colorForStatus(f) : Colors.black12,
                        width: 1.2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Lista com pull-to-refresh
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : filteredTickets.isEmpty
                        ? const Center(child: Text('Nenhum chamado encontrado.'))
                        : RefreshIndicator(
                            color: _kRed,
                            onRefresh: _loadTickets,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: filteredTickets.length,
                              itemBuilder: (context, index) {
                                final ticket = filteredTickets[index];
                                return _ticketCard(ticket);
                              },
                            ),
                          ),
          ),
        ],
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
              _navigateToCreateTicket();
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
  // Função que determina a cor do filtro
}
