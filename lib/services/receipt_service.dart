import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/operation_local.dart';

class ReceiptService {
  static final _fmt = NumberFormat('#,###', 'fr_FR');
  static final _dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');

  static Future<pw.Document> generateReceipt(OperationLocal op) async {
    final pdf = pw.Document();

    final isDeposit = op.type == 'DEPOSIT';
    final typeLabel = isDeposit ? 'DEPOT' : 'RETRAIT';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(80 * PdfPageFormat.mm, 200 * PdfPageFormat.mm),
        margin: const pw.EdgeInsets.all(12),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text('GLOBAL FINANCIAL SOLUTION',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 2),
              pw.Text('Microfinance - Cameroun', style: const pw.TextStyle(fontSize: 8)),
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 4),
              pw.Text('RECU DE $typeLabel',
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 2),
              pw.Text(op.status == 'SYNCED' ? 'CONFIRME' : 'PROVISOIRE',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: op.status == 'SYNCED' ? PdfColors.green : PdfColors.orange,
                )),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 6),
              _line('Date', _dateFmt.format(op.createdAt)),
              _line('Client', op.clientName),
              _line('Compte', op.accountNumber),
              _line('Type', typeLabel),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(width: 1),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('MONTANT', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                    pw.Text('${_fmt.format(op.amount)} FCFA',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),
              if (op.description != null && op.description!.isNotEmpty)
                _line('Motif', op.description!),
              _line('Reference', op.uuid.substring(0, 8).toUpperCase()),
              if (op.serverReference != null)
                _line('Ref. serveur', op.serverReference!),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 4),
              pw.Text('Collecte par agent de terrain',
                style: const pw.TextStyle(fontSize: 8)),
              pw.SizedBox(height: 2),
              pw.Text('Merci pour votre confiance',
                style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic)),
              pw.SizedBox(height: 8),
              pw.BarcodeWidget(
                data: op.uuid,
                barcode: pw.Barcode.qrCode(),
                width: 60,
                height: 60,
              ),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  static pw.Widget _line(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          pw.SizedBox(width: 8),
          pw.Flexible(
            child: pw.Text(value,
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              textAlign: pw.TextAlign.right),
          ),
        ],
      ),
    );
  }

  /// Afficher l'apercu d'impression / partage
  static Future<void> printReceipt(OperationLocal op) async {
    final pdf = await generateReceipt(op);
    await Printing.layoutPdf(onLayout: (_) => pdf.save());
  }

  /// Partager le PDF
  static Future<void> shareReceipt(OperationLocal op) async {
    final pdf = await generateReceipt(op);
    await Printing.sharePdf(bytes: await pdf.save(), filename: 'recu_${op.uuid.substring(0, 8)}.pdf');
  }

  /// Sauvegarder localement
  static Future<String> saveReceipt(OperationLocal op) async {
    final pdf = await generateReceipt(op);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/recus/recu_${op.uuid.substring(0, 8)}.pdf');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(await pdf.save());
    return file.path;
  }
}
