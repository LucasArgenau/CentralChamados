import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:central_chamados_fatec/core/services/machine_service.dart';
import 'package:central_chamados_fatec/data/models/machine_model.dart';

class RoomQrPrintView extends StatelessWidget {
  final String roomId;  // Alterado para String
  final List<String>? onlyMachineIds;

  const RoomQrPrintView({super.key, required this.roomId, this.onlyMachineIds});

  Future<Uint8List> _buildPdf() async {
    final pdf = pw.Document();
    final machines = onlyMachineIds == null
        ? await MachineService().getMachinesByRoom(roomId)  // Passando roomId como String
        : (await MachineService().getMachinesByRoom(roomId))  // Passando roomId como String
            .where((m) => onlyMachineIds!.contains(m.machineId))
            .toList();

    // Verificar se a lista de máquinas está vazia
    if (machines.isEmpty) {
      throw Exception('Não há máquinas na sala para gerar os QR Codes.');
    }

    // Ordenar as máquinas por posição (X, Y)
    machines.sort((a, b) {
      final c = a.posX.compareTo(b.posX);
      return c != 0 ? c : a.posY.compareTo(b.posY);
    });

    const perRow = 3;
    final chunks = <List<MachineModel>>[];
    for (var i = 0; i < machines.length; i += perRow) {
      chunks.add(machines.sublist(i, i + perRow > machines.length ? machines.length : i + perRow));
    }

    for (final row in chunks) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Sala ${roomId.padLeft(2, '0')} - QR Codes', style: pw.TextStyle(fontSize: 18)),
              pw.SizedBox(height: 12),
              pw.Wrap(
                spacing: 16,
                runSpacing: 16,
                children: row.map((m) {
                  return pw.Container(
                    width: (PdfPageFormat.a4.availableWidth - 32) / perRow - 4,
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey700, width: 0.5),
                    ),
                    child: pw.Column(
                      mainAxisSize: pw.MainAxisSize.min,
                      children: [
                        pw.BarcodeWidget(
                          barcode: pw.Barcode.qrCode(),
                          data: m.qrCode, // ex.: ROOM_01_01_01
                          width: 120, // Tamanho do QR Code ajustado
                          height: 120,
                        ),
                        pw.SizedBox(height: 8),
                        pw.Text(m.identificador, style: const pw.TextStyle(fontSize: 12)),
                        pw.Text('Pos ${m.posX}-${m.posY}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      );
    }

    return pdf.save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Imprimir QR • Sala ${roomId.padLeft(2, '0')}')),  // PadLeft para formatar o roomId
      body: PdfPreview(
        build: (_) => _buildPdf(),
        canChangePageFormat: true,
        canChangeOrientation: true,
      ),
    );
  }
}
