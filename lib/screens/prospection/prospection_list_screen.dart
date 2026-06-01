import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../db/local_database.dart';
import '../../models/client_local.dart';

class ProspectionListScreen extends StatefulWidget {
  const ProspectionListScreen({super.key});

  @override
  State<ProspectionListScreen> createState() => _ProspectionListScreenState();
}

class _ProspectionListScreenState extends State<ProspectionListScreen> {
  final _db = LocalDatabase();
  List<ClientLocal> _clients = [];
  int _pendingCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final clients = await _db.getAllLocalClients();
    final pending = await _db.getLocalClientCount(status: 'PENDING');
    if (mounted) {
      setState(() {
        _clients = clients;
        _pendingCount = pending;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Prospects enregistres')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _clients.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: Column(
                    children: [
                      // Barre de stats
                      _buildStatsBar(theme),
                      // Liste
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _clients.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _buildClientCard(_clients[i]),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search, size: 64, color: AppColors.textSecondary),
          SizedBox(height: 16),
          Text('Aucun prospect enregistre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Text('Les prospects crees apparaitront ici.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildStatsBar(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: _pendingCount > 0 ? Colors.orange[50] : Colors.green[50],
      child: Row(
        children: [
          Icon(
            _pendingCount > 0 ? Icons.hourglass_bottom : Icons.check_circle,
            size: 18,
            color: _pendingCount > 0 ? Colors.orange[700] : Colors.green[700],
          ),
          const SizedBox(width: 8),
          Text(
            _pendingCount > 0
                ? '$_pendingCount prospect${_pendingCount > 1 ? 's' : ''} en attente de synchronisation'
                : 'Tous les prospects sont synchronises',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _pendingCount > 0 ? Colors.orange[800] : Colors.green[800],
            ),
          ),
          const Spacer(),
          Text(
            '${_clients.length} total',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildClientCard(ClientLocal client) {
    final date = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(client.createdAt);
    final isPending = client.status == 'PENDING';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showDetail(client),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Photo ou avatar
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: client.photoPath != null ? FileImage(File(client.photoPath!)) : null,
                child: client.photoPath == null
                    ? Text(
                        '${client.firstName.isNotEmpty ? client.firstName[0] : ''}${client.lastName.isNotEmpty ? client.lastName[0] : ''}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              // Infos
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(client.fullName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(client.phone,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                    const SizedBox(height: 2),
                    Text(date,
                        style: TextStyle(fontSize: 11, color: Colors.grey[400])),
                  ],
                ),
              ),
              // Badge statut
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isPending ? Colors.orange[50] : Colors.green[50],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isPending ? Colors.orange[300]! : Colors.green[300]!,
                  ),
                ),
                child: Text(
                  isPending ? 'En attente' : 'Synchro',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isPending ? Colors.orange[800] : Colors.green[800],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetail(ClientLocal client) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => _ProspectDetail(client: client, scrollController: scrollCtrl),
      ),
    );
  }
}

class _ProspectDetail extends StatelessWidget {
  final ClientLocal client;
  final ScrollController scrollController;

  const _ProspectDetail({required this.client, required this.scrollController});

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd/MM/yyyy a HH:mm', 'fr_FR').format(client.createdAt);
    final isPending = client.status == 'PENDING';

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(20),
      children: [
        // Poignee
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Photo + Nom
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundImage: client.photoPath != null ? FileImage(File(client.photoPath!)) : null,
            child: client.photoPath == null
                ? Text(
                    '${client.firstName.isNotEmpty ? client.firstName[0] : ''}${client.lastName.isNotEmpty ? client.lastName[0] : ''}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(client.fullName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: isPending ? Colors.orange[50] : Colors.green[50],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isPending ? 'En attente de sync' : 'Synchronise',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isPending ? Colors.orange[800] : Colors.green[800],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Informations
        _detailSection('Informations personnelles', [
          _detailLine('Telephone', client.phone),
          if (client.city != null) _detailLine('Ville', client.city!),
          if (client.region != null) _detailLine('Region', client.region!),
          if (client.address != null) _detailLine('Adresse', client.address!),
          _detailLine('Enregistre le', date),
        ]),
        const SizedBox(height: 16),

        if (client.idDocumentType != null) ...[
          _detailSection('Piece d\'identite', [
            _detailLine('Type', client.idDocumentType!),
            if (client.idDocumentNumber != null) _detailLine('Numero', client.idDocumentNumber!),
          ]),
          if (client.idDocumentPhotoPath != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(client.idDocumentPhotoPath!),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],

        // Signature
        if (client.signaturePath != null) ...[
          _detailSection('Signature', []),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.file(
                File(client.signaturePath!),
                height: 120,
                width: double.infinity,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _detailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
