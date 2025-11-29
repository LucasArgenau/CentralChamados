import 'package:central_chamados_fatec/modules/home/view/home_funcionario_view.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_create_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:central_chamados_fatec/core/services/ticket_service.dart';
import 'package:provider/provider.dart';

class DashboardFuncionarioView extends StatefulWidget {
  const DashboardFuncionarioView({super.key});

  @override
  State<DashboardFuncionarioView> createState() => _DashboardFuncionarioViewState();
}

class _DashboardFuncionarioViewState extends State<DashboardFuncionarioView> {
  final _ticketService = TicketService();
  late Future<Map<String, int>> _futureDashboard;
  int _selectedIndex = 0; 

  bool _showPieChart = false; // Inicia com o gráfico de barras

  static const Color _kRed = Color(0xFFB71C1C);

  @override
  void initState() {
    super.initState();
    // Obtém o userId do usuário logado
  final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

  // Verifique se o userId não está vazio antes de chamar o método
  if (userId.isNotEmpty) {
    _futureDashboard = _ticketService.getFuncionarioDashboardData(userId); // Passando o userId
  } else {
    print('Erro: usuário não autenticado.');
    // Trate o erro, talvez redirecionando para o login
  }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard de Chamados', style: const TextStyle(color: Colors.white),),
        backgroundColor: _kRed,
        iconTheme: const IconThemeData(color: Colors.white),
        actionsIconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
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
        future: _futureDashboard, // Dados de Dashboard filtrados para o Funcionário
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

          final data = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCardsResume(data),
                const SizedBox(height: 24),
                _buildToggleButton(),
                const SizedBox(height: 24),
                // Exibe o gráfico conforme a seleção
                _showPieChart ? _buildPieChart(data) : _buildBarChart(data),
              ],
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
                MaterialPageRoute(builder: (context) => TicketCreateView()),
              );
              break;
            case 2:
            Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HomeFuncionarioView()),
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
                color: _kRed,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCard(
                title: 'Em andamento',
                value: data['Em andamento'] ?? 0,
                color: Colors.orangeAccent,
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
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCard(
                title: 'Total',
                value: data['total'] ?? 0,
                color: Colors.blueAccent,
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
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
      shadowColor: color.withOpacity(0.2),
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
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value.toString(),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 24,
                color: color,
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
        backgroundColor: _kRed,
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
          height: 250,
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
          height: 250,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      if (value % 1 == 0) {
                        return Text(value.toInt().toString());
                      }
                      return const SizedBox.shrink();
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
                horizontalInterval: 1, 
                getDrawingHorizontalLine: (value) {
                  if (value % 1 == 0) {
                    return FlLine(
                      color: Colors.black.withOpacity(0.3),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    );
                  }
                  return FlLine(
                    color: Colors.transparent,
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
                      width: 20,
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
