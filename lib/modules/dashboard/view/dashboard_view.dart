import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:central_chamados_fatec/core/services/ticket_service.dart';
import 'package:provider/provider.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final _ticketService = TicketService();
  late Future<Map<String, int>> _futureDashboard;
  int _selectedIndex = 0; 

  bool _showPieChart = false; // Inicia com o gráfico de barras

  static const Color _kRed = Color(0xFFB71C1C);

  @override
  void initState() {
    super.initState();
    _futureDashboard = _ticketService.getDashboardData(); // Dados para o Dashboard
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard de Chamados', style: const TextStyle(color: Colors.white),),
        backgroundColor: _kRed,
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
      body: FutureBuilder<Map<String, int>>(
        future: _futureDashboard, // Dados de Dashboard
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Erro ao carregar dados: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('Sem dados para exibir.'));
          }

          final data = snapshot.data!; // Dados de chamados

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCardsResume(data),
                const SizedBox(height: 24),
                _buildToggleButton(), // Botão para alternar entre gráficos
                const SizedBox(height: 24),
                // Exibe o gráfico conforme a seleção
                _showPieChart ? _buildPieChart(data) : _buildBarChart(data),
              ],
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

  // Cartões de resumo (cards) com sombras e bordas arredondadas
  Widget _buildCardsResume(Map<String, int> data) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildCard(
                title: 'Em aberto',
                value: data['Em aberto'] ?? 0,
                color: _kRed, // Usando a cor principal do projeto
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCard(
                title: 'Em andamento',
                value: data['Em andamento'] ?? 0,
                color: Colors.orangeAccent, // Cor secundária
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildCard(
                title: 'Concluídos',
                value: data['Concluído'] ?? 0,
                color: Colors.green, // Cor de concluídos
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCard(
                title: 'Total',
                value: data['total'] ?? 0,
                color: Colors.blueAccent, // Cor do total
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Cartão com bordas arredondadas e sombra
  Widget _buildCard({
    required String title,
    required int value,
    required Color color,
  }) {
    return Card(
      elevation: 8, // Elevação mais suave e consistente com o estilo do projeto
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Borda mais arredondada
      color: Colors.white, // Cor de fundo do card
      shadowColor: color.withOpacity(0.2), // Sombra com a cor do cartão
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color, // Cor do título combinando com o card
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value.toString(),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 24,
                color: color, // Cor do valor combinando com o card
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Botão para alternar entre o gráfico de pizza e o gráfico de barras
  Widget _buildToggleButton() {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _showPieChart = !_showPieChart; // Alterna entre os gráficos
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: _kRed, // Cor do botão
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(_showPieChart ? 'Mostrar Gráfico de Barras' : 'Mostrar Gráfico de Pizza'),
    );
  }

  // Gráfico de Pizza aprimorado com animações, legendas e rótulos
  Widget _buildPieChart(Map<String, int> data) {
    final total = (data['Em aberto'] ?? 0) + (data['Em andamento'] ?? 0) + (data['Concluído'] ?? 0);
    if (total == 0) {
      return const Center(child: Text('Nenhum chamado para exibir no gráfico.'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Distribuição por status',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 250,  // Tamanho do gráfico
          child: PieChart(
            PieChartData(
              sectionsSpace: 4,
              centerSpaceRadius: 50,
              sections: [
                if (data['Em aberto']! > 0)
                  PieChartSectionData(
                    value: data['Em aberto']!.toDouble(),
                    title: '${(data['Em aberto']! / total * 100).toStringAsFixed(1)}%',
                    color: Colors.redAccent,
                    radius: 70,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                if (data['Em andamento']! > 0)
                  PieChartSectionData(
                    value: data['Em andamento']!.toDouble(),
                    title: '${(data['Em andamento']! / total * 100).toStringAsFixed(1)}%',
                    color: Colors.orangeAccent,
                    radius: 70,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                if (data['Concluído']! > 0)
                  PieChartSectionData(
                    value: data['Concluído']!.toDouble(),
                    title: '${(data['Concluído']! / total * 100).toStringAsFixed(1)}%',
                    color: Colors.green,
                    radius: 70,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
              ],
            ),
          ),
        ),
        // Legenda
        const SizedBox(height: 12),
        Row(
          children: [
            _buildLegend('Em aberto', Colors.redAccent),
            _buildLegend('Em andamento', Colors.orangeAccent),
            _buildLegend('Concluído', Colors.green),
          ],
        ),
      ],
    );
  }

  // Função para criar uma legenda com cor e título
  Widget _buildLegend(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(title),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildBarChart(Map<String, int> data) {
    final items = [
      _BarItem('Aberto', data['Em aberto']!.toDouble(), Colors.redAccent),
      _BarItem('Andamento', data['Em andamento']!.toDouble(), Colors.orangeAccent),
      _BarItem('Concluído', data['Concluído']!.toDouble(), Colors.green),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gráfico de barras por status',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 250,  // Tamanho do gráfico
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      // Mostra apenas valores inteiros no eixo Y
                      if (value % 1 == 0) {
                        return Text(value.toInt().toString());
                      }
                      return const SizedBox.shrink();  // Não mostra valores decimais
                    },
                  ),
                ),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= items.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          items[index].label,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: true, border: Border.all(color: Colors.black, width: 1)),
              gridData: FlGridData(
                show: true, 
                drawVerticalLine: false, 
                drawHorizontalLine: true,
                horizontalInterval: 1,  // Ajusta para desenhar linhas somente para valores inteiros
                getDrawingHorizontalLine: (value) {
                  // Retorna uma linha pontilhada apenas para valores inteiros
                  if (value % 1 == 0) {
                    return FlLine(
                      color: Colors.black.withOpacity(0.3),
                      strokeWidth: 1,
                      dashArray: [4, 4],  // Linha pontilhada
                    );
                  }
                  return FlLine(
                    color: Colors.transparent,  // Não desenha linha para valores não inteiros
                  );
                },
              ),
              barGroups: List.generate(items.length, (index) {
                final item = items[index];
                return BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: item.value,
                      color: item.color,
                      width: 20,  // Barras mais largas
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(10),
                        topRight: Radius.circular(10),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

class _BarItem {
  final String label;
  final double value;
  final Color color;

  _BarItem(this.label, this.value, this.color);
}
