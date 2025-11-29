import 'package:central_chamados_fatec/modules/dashboard/view/dashboard_funcionario_view.dart';
import 'package:central_chamados_fatec/modules/home/view/home_funcionario_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:central_chamados_fatec/core/services/ticket_service.dart';
import 'package:central_chamados_fatec/data/models/ticket_model.dart';
import 'package:central_chamados_fatec/modules/login/view/login_view_model.dart';
import 'package:central_chamados_fatec/core/services/room_service.dart';

class TicketCreateView extends StatefulWidget {
  const TicketCreateView({super.key});

  @override
  State<TicketCreateView> createState() => _TicketCreateViewState();
}

class _TicketCreateViewState extends State<TicketCreateView> {
  final _formKey = GlobalKey<FormState>();
  final _manualCodeController = TextEditingController();

  int _selectedIndex = 1; // Estamos na tela "Abrir Chamado"
  String descricao = '';
  String urgencia = 'Normal';
  String selectedProblema = 'Não está atualizado!';
  String roomId = ''; // ID da sala
  String posX = '';
  String posY = '';
  bool isQRCodeScanning = false;

  // NOVO (mobile_scanner):
  final MobileScannerController _scannerController = MobileScannerController(
    formats: [BarcodeFormat.qrCode], // Foca só em QR
  );
  final GlobalKey _qrKey = GlobalKey(debugLabel: 'QR');

  // Paleta Fatec
  static const Color _kRed = Color(0xFFB71C1C);

  // Service de salas
  final RoomService _roomService = RoomService();

  @override
  void dispose() {
    _scannerController.dispose(); // novo
    _manualCodeController.dispose();
    super.dispose();
  }

  void _navigateToCreateTicket() {}

  void _startQRCodeScanning() {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scanner de QRCode só funciona no app mobile.')),
      );
      return;
    }
    setState(() => isQRCodeScanning = true);
  }

  Future<void> _onQRCodeCaptured(String? code) async {
    if (code == null || code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falha ao ler o QRCode, tente novamente.')),
      );
      return;
    }

    // Para evitar leituras múltiplas, pare o scanner antes de processar
    await _scannerController.stop();
    if (!mounted) return;

    setState(() => isQRCodeScanning = false);

    final machineCode = code.trim(); // ex.: ROOM_<roomId>_02_02
    print('QR lido (bruto): "$machineCode"');

    String? roomIdFromQr;
    String? newPosX;
    String? newPosY;

    // Formato atual: ROOM_<roomId>_posX_posY
    if (machineCode.startsWith('ROOM_')) {
      final parts = machineCode.split('_');
      // ROOM_abc123_02_02 -> ['ROOM', 'abc123', '02', '02']

      if (parts.length >= 4) {
        roomIdFromQr = parts[1]; // 'abc123'
        newPosX = parts[2]; // '02'
        newPosY = parts[3]; // '02'
      }
    }

    if (roomIdFromQr == null || newPosX == null || newPosY == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QRCode inválido ou sala não encontrada.')),
      );
      return;
    }

    // Busca o NOME da sala pelo roomId
    final roomName = await _roomService.getRoomNameByIdSimple(roomIdFromQr);
    if (!mounted) return;

    // Remove espaços do nome
    final nomeSemEspacos = roomName.replaceAll(' ', '');

    // Monta o identificador no formato que você quer: NomeSemEspacos-posX_posY
    final displayCode = '$nomeSemEspacos-${newPosX}_${newPosY}';

    setState(() {
      roomId = roomIdFromQr!;
      posX = newPosX!;
      posY = newPosY!;
      // se quiser guardar o identificador para mostrar em outro lugar:
      // machineIdentifier = displayCode;
    });

    print('Identificador da máquina (montado): $displayCode');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Máquina vinculada: $displayCode')),
    );
  }

  Future<void> _openManualDialog() async {
    _manualCodeController.clear();
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => AlertDialog(
        title: const Text('Digitar Número'),
        content: TextField(
          controller: _manualCodeController,
          decoration: const InputDecoration(
            hintText: 'Ex.: Lab4-01_02 ou ROOM_<roomId>_01_02',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final code = _manualCodeController.text.trim();
              if (code.isEmpty) return;

              // Primeiro descobre o roomId com a lógica antiga
              final foundRoomId = await getRoomIdFromName(code);
              if (!mounted) return;

              // Tenta extrair posX/posY do código digitado (mesma ideia do QR)
              String tempPosX = '';
              String tempPosY = '';

              // Formato ROOM_<roomId>_posX_posY
              if (code.startsWith('ROOM_')) {
                final parts = code.split('_');
                if (parts.length >= 4) {
                  tempPosX = parts[2];
                  tempPosY = parts[3];
                }
              }
              // Formato NomeSala-XX_YY (Lab4-01_02)
              else if (code.contains('-') && code.contains('_')) {
                final dashParts = code.split('-'); // ['Lab4', '01_02']
                if (dashParts.length >= 2) {
                  final posParts = dashParts[1].split('_'); // ['01', '02']
                  if (posParts.length >= 2) {
                    tempPosX = posParts[0];
                    tempPosY = posParts[1];
                  }
                }
              }

              setState(() {
                roomId = foundRoomId;
                if (tempPosX.isNotEmpty) posX = tempPosX;
                if (tempPosY.isNotEmpty) posY = tempPosY;
              });

              Navigator.pop(context);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  Widget _requiredLabel(String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text),
        const SizedBox(width: 4),
        const Text(
          '*',
          style: TextStyle(color: Colors.red),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loginVM = Provider.of<LoginViewModel>(context);

    if (loginVM.user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, '/login');
      });
      return const SizedBox.shrink();
    }

    final ThemeData base = Theme.of(context);
    final ThemeData noOverlayTheme = base.copyWith(
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
    );

    final theme = Theme.of(context);

    return Theme(
      data: noOverlayTheme,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _kRed,
          centerTitle: true,
          title: const Text(
            'Novo Chamado',
            style: TextStyle(color: Colors.white),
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
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: isQRCodeScanning
                  ? Column(
                      children: [
                        Expanded(
                          child: MobileScanner(
                            key: _qrKey,
                            controller: _scannerController,
                            onDetect: (capture) {
                              final barcodes = capture.barcodes;
                              if (barcodes.isNotEmpty) {
                                final code = barcodes.first.rawValue ?? '';
                                _onQRCodeCaptured(code);
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () async {
                              await _scannerController.stop();
                              if (!mounted) return;
                              setState(() => isQRCodeScanning = false);
                            },
                            child: const Text('Cancelar leitura'),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(100),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ).merge(
                                    ButtonStyle(
                                      overlayColor: MaterialStateProperty.all(Colors.transparent),
                                    ),
                                  ),
                                  onPressed: _startQRCodeScanning,
                                  child: const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.camera_alt, size: 28),
                                      SizedBox(height: 8),
                                      Text('Scanear QRCode'),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(100),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ).merge(
                                    ButtonStyle(
                                      overlayColor: MaterialStateProperty.all(Colors.transparent),
                                    ),
                                  ),
                                  onPressed: _openManualDialog,
                                  child: const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.edit_note, size: 28),
                                      SizedBox(height: 8),
                                      Text('Digitar Número'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Agora só mostra a máquina vinculada se tiver roomId + posX + posY
                          if (roomId.isNotEmpty && posX.isNotEmpty && posY.isNotEmpty)
                            FutureBuilder<String>(
                              future: getMachineIdentifier(roomId, posX, posY),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const CircularProgressIndicator();
                                }
                                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Máquina vinculada: ${snapshot.data}',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  );
                                } else {
                                  return const SizedBox.shrink();
                                }
                              },
                            ),

                          const SizedBox(height: 16),

                          DropdownButtonFormField<String>(
                            value: urgencia,
                            items: const [
                              DropdownMenuItem(value: 'Normal', child: Text('Normal')),
                              DropdownMenuItem(value: 'Urgente', child: Text('Urgente')),
                            ],
                            onChanged: (v) => setState(() => urgencia = v ?? 'Normal'),
                            decoration: InputDecoration(
                              label: _requiredLabel('Nível de Urgência'),
                              border: const OutlineInputBorder(),
                            ),
                          ),

                          const SizedBox(height: 12),

                          DropdownButtonFormField<String>(
                            value: selectedProblema,
                            items: const [
                              DropdownMenuItem(
                                  value: 'Não está atualizado!', child: Text('Não está atualizado!')),
                              DropdownMenuItem(value: 'Não liga!', child: Text('Não liga!')),
                              DropdownMenuItem(value: 'Não projeta!', child: Text('Não projeta!')),
                              DropdownMenuItem(value: 'Sem internet!', child: Text('Sem internet!')),
                              DropdownMenuItem(
                                  value: 'Precisa de manutenção!', child: Text('Precisa de manutenção!')),
                              DropdownMenuItem(value: 'Não sei definir.', child: Text('Não sei definir.')),
                              DropdownMenuItem(value: 'Outros.', child: Text('Outros.')),
                            ],
                            onChanged: (v) => setState(() => selectedProblema = v ?? selectedProblema),
                            decoration: InputDecoration(
                              label: _requiredLabel('Possíveis Problemas'),
                              border: const OutlineInputBorder(),
                            ),
                          ),

                          const SizedBox(height: 12),

                          TextFormField(
                            maxLines: 4,
                            decoration: InputDecoration(
                              label: _requiredLabel('Descrição do Problema:'),
                              alignLabelWithHint: true,
                              border: const OutlineInputBorder(),
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'Insira a descrição do problema.' : null,
                            onSaved: (v) => descricao = v!.trim(),
                          ),

                          const SizedBox(height: 16),

                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () async {
                                if (!(_formKey.currentState?.validate() ?? false)) return;
                                _formKey.currentState?.save();

                                final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                                if (uid.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Sessão inválida. Faça login novamente.')),
                                  );
                                  Navigator.pushReplacementNamed(context, '/login');
                                  return;
                                }
                                if (roomId.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Vincule uma máquina/sala antes de enviar.')),
                                  );
                                  return;
                                }

                                try {
                                  final newTicket = TicketModel(
                                    ticketId: '',
                                    userId: uid,
                                    roomId: roomId,
                                    status: 'Em aberto',
                                    descricaoProblema: descricao,
                                    problemaPadrao: selectedProblema,
                                    prioridade: urgencia,
                                    criadoEm: DateTime.now(),
                                    comentarios: [],
                                  );

                                  await TicketService().addTicket(newTicket);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Chamado enviado com sucesso.')),
                                  );
                                  Navigator.pop(context);
                                } catch (e) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Erro ao enviar chamado: $e')),
                                  );
                                }
                              },
                              child: const Text('Enviar'),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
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
                  MaterialPageRoute(builder: (context) => const DashboardFuncionarioView()),
                );
                break;
              case 1:
                _navigateToCreateTicket();
                break;
              case 2:
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const HomeFuncionarioView()),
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
      ),
    );
  }

  // Função que busca o identificador da máquina usando roomId + posX + posY
  Future<String> getMachineIdentifier(String roomId, String posX, String posY) async {
    try {
      // Se posX/posY estiverem salvos como int no Firestore, faz o parse
      final intPosX = int.tryParse(posX) ?? posX;
      final intPosY = int.tryParse(posY) ?? posY;

      Query query = FirebaseFirestore.instance
          .collection('machines')
          .where('roomId', isEqualTo: roomId);

      query = query.where('posX', isEqualTo: intPosX);
      query = query.where('posY', isEqualTo: intPosY);

      final machineDoc = await query.limit(1).get();

      if (machineDoc.docs.isNotEmpty) {
        final machineData = machineDoc.docs.first.data() as Map<String, dynamic>;
        return machineData['identificador'] ?? ''; // Retorna o identificador da máquina
      }
    } catch (e) {
      print('Erro ao buscar identificador da máquina: $e');
    }
    return ''; // Retorna vazio se não encontrar
  }

  // Função que busca o roomId a partir do código digitado ou lido.
  Future<String> getRoomIdFromName(String code) async {
    try {
      final raw = code.trim();
      if (raw.isEmpty) return '';

      // QR gerado: ROOM_<roomId>_<x>_<y>
      if (raw.startsWith('ROOM_')) {
        final parts = raw.split('_');
        if (parts.length >= 2 && parts[1].isNotEmpty) return parts[1];
      }

      // MÁQUINA em /machines pelo campo correto: identificador
      final mTop = await FirebaseFirestore.instance
          .collection('machines')
          .where('identificador', isEqualTo: raw)
          .limit(1)
          .get();
      if (mTop.docs.isNotEmpty) {
        final data = mTop.docs.first.data();
        final rid = data['roomId'];
        if (rid is String && rid.isNotEmpty) return rid;
        if (rid is DocumentReference) return rid.id;
      }

      // MÁQUINA em qualquer subcoleção "machines"
      final mGroup = await FirebaseFirestore.instance
          .collectionGroup('machines')
          .where('identificador', isEqualTo: raw)
          .limit(1)
          .get();
      if (mGroup.docs.isNotEmpty) {
        final doc = mGroup.docs.first;
        final data = doc.data();
        final rid = data['roomId'];
        if (rid is String && rid.isNotEmpty) return rid;
        if (rid is DocumentReference) return rid.id;
        final parentRoom = doc.reference.parent.parent;
        if (parentRoom != null) return parentRoom.id;
      }

      // Fallback por sala: "Lab4" -> "Lab 4" e "Lab4"
      final prefix = raw.contains('-') ? raw.split('-').first.trim() : raw;
      final withSpace = _insertSpaceBetweenLettersAndDigits(prefix);

      for (final candidate in <String>{withSpace, prefix}) {
        final rSnap = await FirebaseFirestore.instance
            .collection('rooms')
            .where('nome', isEqualTo: candidate)
            .limit(1)
            .get();
        if (rSnap.docs.isNotEmpty) return rSnap.docs.first.id;
      }

      return '';
    } catch (_) {
      return '';
    }
  }

  // "Lab4" -> "Lab 4"
  String _insertSpaceBetweenLettersAndDigits(String s) {
    final m = RegExp(r'^(\D+)(\d+)$').firstMatch(s);
    if (m == null) return s;
    return '${m.group(1)!.trimRight()} ${m.group(2)!}';
  }
}
