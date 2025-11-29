import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_suporte_view.dart';
import 'package:central_chamados_fatec/modules/rooms/view/room_list_view.dart';
import 'package:central_chamados_fatec/modules/tickets/view/ticket_filters_view.dart';
import 'package:central_chamados_fatec/modules/users/view/user_list_view.dart';
import 'package:flutter/material.dart';
import 'package:central_chamados_fatec/data/models/machine_model.dart';
import 'package:central_chamados_fatec/core/services/machine_service.dart';
import 'package:central_chamados_fatec/core/services/room_service.dart';  // Para buscar o nome da sala
import 'package:provider/provider.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';

class MachineEditView extends StatefulWidget {
  final String roomId; // Alterado para String
  final MachineModel? machine;
  const MachineEditView({super.key, required this.roomId, this.machine});

  @override
  State<MachineEditView> createState() => _MachineEditViewState();
}

class _MachineEditViewState extends State<MachineEditView> {
  final _formKey = GlobalKey<FormState>();
  final _descricaoCtrl = TextEditingController();
  final _posXCtrl = TextEditingController();
  final _posYCtrl = TextEditingController();
  late MachineStatus _status;
  String? roomName;  // Para armazenar o nome da sala

  int _selectedIndex = 4; // Item selecionado na BottomNavigationBar

  @override
  void initState() {
    super.initState();
    if (widget.machine != null) {
      _descricaoCtrl.text = widget.machine!.descricao;
      _posXCtrl.text = widget.machine!.posX.toString();
      _posYCtrl.text = widget.machine!.posY.toString();
      _status = widget.machine!.status;
    } else {
      _status = MachineStatus.ativo; // Valor inicial
    }
    _getRoomName();  // Carregar o nome da sala
  }

  @override
  void dispose() {
    _descricaoCtrl.dispose();
    _posXCtrl.dispose();
    _posYCtrl.dispose();
    super.dispose();
  }

  // Função para buscar o nome da sala a partir do roomId
  Future<void> _getRoomName() async {
    try {
      final room = await RoomService().getRoomById(widget.roomId);
      if (room != null) {
        setState(() {
          // Remover espaços ou usar _ para espaços
          roomName = room.nome.replaceAll(' ', '');  // Remove os espaços
        });
      }
    } catch (e) {
      print('Erro ao carregar o nome da sala: $e');
    }
  }

  // helper numérico p/ posX/posY
  String _pad2Num(int n) => n.toString().padLeft(2, '0');

  // formata a “parte da sala” sem converter à força para int
  String _roomPart(String roomId) {
    final n = int.tryParse(roomId);
    return n != null ? n.toString().padLeft(2, '0') : roomId; // se for número, zero-pad; senão, usa como está
  }

  String _buildIdentificador({
    required String roomId, // Alterado para String
    required int posX,
    required int posY,
  }) {
    // Ex.: Room01-01_01  (se roomId não for numérico, fica Room<B2gJ8e...>-01_01)
    return '${roomName ?? 'Sala'}-${_pad2Num(posX)}_${_pad2Num(posY)}';
  }

  String _buildQrPayload({
    required String roomId, // Alterado para String
    required int posX,
    required int posY,
  }) {
    // Ex.: ROOM_01_01_01  (ou ROOM_B2gJ8e..._01_01 se não for numérico)
    return 'ROOM_${roomName ?? 'Room'}_${_pad2Num(posX)}_${_pad2Num(posY)}';
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    final posX = int.parse(_posXCtrl.text);
    final posY = int.parse(_posYCtrl.text);
    final ident = _buildIdentificador(roomId: widget.roomId, posX: posX, posY: posY);
    final qr = _buildQrPayload(roomId: widget.roomId, posX: posX, posY: posY);

    try {
      if (widget.machine == null) {
        // Criar
        await MachineService().createMachine(
          roomId: widget.roomId, // Passando roomId como String
          identificador: ident,
          descricao: _descricaoCtrl.text.trim(),
          status: _status,
          posX: posX,
          posY: posY,
          qrCode: qr,  // Agora a string qrCode é atribuída corretamente
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Máquina criada com sucesso.')),
        );
      } else {
        // Atualizar
        final updated = MachineModel(
          machineId: widget.machine!.machineId,
          roomId: widget.roomId, // Passando roomId como String
          identificador: ident,
          descricao: _descricaoCtrl.text.trim(),
          status: _status,
          posX: posX,
          posY: posY,
          qrCode: qr,  // QR Code atualizado
          criadoEm: widget.machine!.criadoEm,
          atualizadoEm: DateTime.now(),
        );
        await MachineService().updateMachine(updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Máquina atualizada com sucesso.')),
        );
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      // Caso haja algum erro durante a criação ou atualização
      print('Erro ao salvar máquina: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar a máquina: $e')),

      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.machine != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _kRed,  // Cor vermelha no AppBar
        centerTitle: true,  // Título centralizado
        title: Text(isEdit ? 'Editar Máquina' : 'Nova Máquina', style: const TextStyle(color: Colors.white)),  // Cor do título branca
        iconTheme: const IconThemeData(color: Colors.white),  // Ícones brancos
        actionsIconTheme: const IconThemeData(color: Colors.white), // Ícones de ações brancos
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              roomName == null
                  ? const CircularProgressIndicator()  // Carregando nome da sala
                  : Text('Sala: $roomName', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descricaoCtrl,
                decoration: InputDecoration(
                  labelText: 'Descrição',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _posXCtrl,
                decoration: InputDecoration(
                  labelText: 'Linha (posX)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (v) => v == null || v.isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _posYCtrl,
                decoration: InputDecoration(
                  labelText: 'Coluna (posY)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (v) => v == null || v.isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<MachineStatus>(
                value: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: MachineStatus.values.map((s) {
                  return DropdownMenuItem(value: s, child: Text(s.name));
                }).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _onSave,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),  // Bordas arredondadas
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(isEdit ? 'Salvar alterações' : 'Criar máquina'),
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
