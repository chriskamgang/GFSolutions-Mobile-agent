import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../db/local_database.dart';
import '../../models/operation_local.dart';
import '../../models/cash_session.dart';
import '../../providers/auth_provider.dart';

class RapportScreen extends StatefulWidget {
  const RapportScreen({super.key});

  @override
  State<RapportScreen> createState() => _RapportScreenState();
}

class _RapportScreenState extends State<RapportScreen> {
  final _db = LocalDatabase();
  final _fmt = NumberFormat('#,##0', 'fr_FR');

  bool _loading = true;
  Map<String, dynamic> _summary = {};
  List<OperationLocal> _operations = [];
  CashSession? _session;
  int _prospectsCount = 0;
  int _surveysCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _db.getTodaySummary(),
        _db.getTodayOperations(),
        _db.getOpenSession(),
        _db.getLocalClientCount(),
        _db.getSurveyCount(),
      ]);

      setState(() {
        _summary = results[0] as Map<String, dynamic>;
        _operations = results[1] as List<OperationLocal>;
        _session = results[2] as CashSession?;
        _prospectsCount = results[3] as int;
        _surveysCount = results[4] as int;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  double get _closingBalance {
    if (_session == null) return 0;
    return _session!.openingBalance + _summary['depositTotal'] - _summary['withdrawalTotal'];
  }

  Future<void> _exportPdf() async {
    final auth = context.read<AuthProvider>();
    final agent = auth.agent;
    final agentName = agent?.fullName ?? 'Agent';
    final agencyName = agent?.agencyName ?? '';

    final pdf = pw.Document();
    final today = DateTime.now();
    final dateStr = DateFormat('dd/MM/yyyy').format(today);
    final timeStr = DateFormat('HH:mm').format(today);

    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // En-tete
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('GLOBAL FINANCIAL SOLUTION',
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold,
                        color: const PdfColor.fromInt(0xFF1B2A4A))),
                pw.Text('Application Agent Terrain', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text('RAPPORT JOURNALIER', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                pw.Text('$dateStr a $timeStr', style: const pw.TextStyle(fontSize: 10)),
              ]),
            ],
          ),
          pw.Divider(thickness: 1.5, color: const PdfColor.fromInt(0xFFF5A623)),
          pw.SizedBox(height: 12),

          // Infos agent
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFF8F9FA),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Agent : $agentName', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                if (agencyName.isNotEmpty) pw.Text('Agence : $agencyName'),
                pw.Text('Date : $dateStr'),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // KPIs
          pw.Text('RESUME DE LA JOURNEE', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12,
              color: const PdfColor.fromInt(0xFF1B2A4A))),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1),
              2: const pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF1B2A4A)),
                children: [
                  _pdfCell('Indicateur', isHeader: true),
                  _pdfCell('Nombre', isHeader: true),
                  _pdfCell('Montant (FCFA)', isHeader: true),
                ],
              ),
              pw.TableRow(children: [
                _pdfCell('Collectes (depots)'),
                _pdfCell('${_summary['depositCount'] ?? 0}'),
                _pdfCell(_fmt.format((_summary['depositTotal'] ?? 0).toInt())),
              ]),
              pw.TableRow(children: [
                _pdfCell('Retraits'),
                _pdfCell('${_summary['withdrawalCount'] ?? 0}'),
                _pdfCell(_fmt.format((_summary['withdrawalTotal'] ?? 0).toInt())),
              ]),
              pw.TableRow(children: [
                _pdfCell('Prospects enregistres'),
                _pdfCell('$_prospectsCount'),
                _pdfCell('-'),
              ]),
              pw.TableRow(children: [
                _pdfCell('Enquetes remplies'),
                _pdfCell('$_surveysCount'),
                _pdfCell('-'),
              ]),
            ],
          ),
          pw.SizedBox(height: 20),

          // Position de caisse
          if (_session != null) ...[
            pw.Text('POSITION DE CAISSE', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12,
                color: const PdfColor.fromInt(0xFF1B2A4A))),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(children: [
                  _pdfCell('Solde ouverture'), _pdfCell(_fmt.format(_session!.openingBalance.toInt())),
                ]),
                pw.TableRow(children: [
                  _pdfCell('Total collectes (+)'), _pdfCell(_fmt.format((_summary['depositTotal'] ?? 0).toInt())),
                ]),
                pw.TableRow(children: [
                  _pdfCell('Total retraits (-)'), _pdfCell(_fmt.format((_summary['withdrawalTotal'] ?? 0).toInt())),
                ]),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFE8F5E9)),
                  children: [
                    _pdfCell('Solde theorique', bold: true), _pdfCell(_fmt.format(_closingBalance.toInt()), bold: true),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
          ],

          // Detail operations
          if (_operations.isNotEmpty) ...[
            pw.Text('DETAIL DES OPERATIONS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12,
                color: const PdfColor.fromInt(0xFF1B2A4A))),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              columnWidths: {
                0: const pw.FlexColumnWidth(2),
                1: const pw.FlexColumnWidth(1),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(1),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF1B2A4A)),
                  children: [
                    _pdfCell('Client', isHeader: true),
                    _pdfCell('Type', isHeader: true),
                    _pdfCell('Montant', isHeader: true),
                    _pdfCell('Statut', isHeader: true),
                  ],
                ),
                ..._operations.map((op) => pw.TableRow(children: [
                  _pdfCell(op.clientName, small: true),
                  _pdfCell(op.type == 'DEPOSIT' ? 'Collecte' : 'Retrait', small: true),
                  _pdfCell(_fmt.format(op.amount.toInt()), small: true),
                  _pdfCell(op.status == 'SYNCED' ? 'Sync' : op.status == 'FAILED' ? 'Echec' : 'Attente', small: true),
                ])),
              ],
            ),
          ],

          pw.Spacer(),
          pw.Divider(color: PdfColors.grey400),
          pw.Text('Rapport genere le $dateStr a $timeStr — GFS Agent Terrain v1.0',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)),
        ],
      ),
    ));

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  pw.Widget _pdfCell(String text, {bool isHeader = false, bool bold = false, bool small = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: small ? 9 : 10,
          fontWeight: (isHeader || bold) ? pw.FontWeight.bold : null,
          color: isHeader ? PdfColors.white : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final agentName = auth.agent?.fullName ?? 'Agent';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapport journalier'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          if (!_loading)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Exporter PDF',
              onPressed: _exportPdf,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Bandeau agent
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, Color(0xFF2A3F6B)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            agentName,
                            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat("EEEE d MMMM yyyy", 'fr_FR').format(DateTime.now()),
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // KPI Cards
                    _sectionTitle(theme, 'Resume de la journee'),
                    const SizedBox(height: 10),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                      children: [
                        _kpiCard(
                          label: 'Collectes',
                          count: _summary['depositCount'] ?? 0,
                          amount: (_summary['depositTotal'] ?? 0).toDouble(),
                          icon: Icons.arrow_downward,
                          color: Colors.green,
                        ),
                        _kpiCard(
                          label: 'Retraits',
                          count: _summary['withdrawalCount'] ?? 0,
                          amount: (_summary['withdrawalTotal'] ?? 0).toDouble(),
                          icon: Icons.arrow_upward,
                          color: Colors.red,
                        ),
                        _kpiCard(
                          label: 'Prospects',
                          count: _prospectsCount,
                          icon: Icons.person_add,
                          color: Colors.blue,
                        ),
                        _kpiCard(
                          label: 'Enquetes',
                          count: _surveysCount,
                          icon: Icons.assignment,
                          color: Colors.purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Position de caisse
                    if (_session != null) ...[
                      _sectionTitle(theme, 'Position de caisse'),
                      const SizedBox(height: 10),
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _cashRow('Solde ouverture', _session!.openingBalance, color: AppColors.primary),
                              const Divider(height: 20),
                              _cashRow('+ Collectes', (_summary['depositTotal'] ?? 0).toDouble(), color: Colors.green),
                              _cashRow('- Retraits', (_summary['withdrawalTotal'] ?? 0).toDouble(), color: Colors.red),
                              const Divider(height: 20),
                              _cashRow(
                                'Solde theorique',
                                _closingBalance,
                                color: AppColors.accent,
                                bold: true,
                                large: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Ops en attente
                    if ((_summary['pendingCount'] ?? 0) > 0) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.sync_problem, color: Colors.orange),
                            const SizedBox(width: 10),
                            Text(
                              '${_summary['pendingCount']} operation(s) en attente de synchronisation',
                              style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Liste operations
                    if (_operations.isNotEmpty) ...[
                      _sectionTitle(theme, 'Operations du jour (${_operations.length})'),
                      const SizedBox(height: 10),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _operations.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (ctx, i) {
                          final op = _operations[i];
                          final isDeposit = op.type == 'DEPOSIT';
                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isDeposit ? Colors.green : Colors.red).withValues(alpha: 0.1),
                                child: Icon(
                                  isDeposit ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: isDeposit ? Colors.green : Colors.red,
                                  size: 20,
                                ),
                              ),
                              title: Text(op.clientName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              subtitle: Text(
                                '${isDeposit ? 'Collecte' : 'Retrait'} • ${op.accountNumber}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${isDeposit ? '+' : '-'} ${_fmt.format(op.amount.toInt())} F',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDeposit ? Colors.green : Colors.red,
                                    ),
                                  ),
                                  _statusBadge(op.status),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ] else ...[
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Column(
                            children: [
                              Icon(Icons.inbox_outlined, size: 56, color: Colors.grey[300]),
                              const SizedBox(height: 12),
                              Text(
                                'Aucune operation aujourd\'hui',
                                style: TextStyle(color: Colors.grey[500], fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _exportPdf,
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text('Exporter le rapport PDF'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
    );
  }

  Widget _kpiCard({
    required String label,
    required int count,
    double? amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
          Text(
            '$count',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color),
          ),
          if (amount != null)
            Text(
              '${_fmt.format(amount.toInt())} F',
              style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.8)),
            ),
        ],
      ),
    );
  }

  Widget _cashRow(String label, double amount, {Color? color, bool bold = false, bool large = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: large ? 14 : 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          '${_fmt.format(amount.toInt())} FCFA',
          style: TextStyle(
            fontSize: large ? 16 : 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    String label;
    switch (status) {
      case 'SYNCED':
        color = Colors.green;
        label = 'Sync';
        break;
      case 'FAILED':
        color = Colors.red;
        label = 'Echec';
        break;
      default:
        color = Colors.orange;
        label = 'Attente';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
