import 'package:flutter/foundation.dart';
import '../db/local_database.dart';
import 'api_service.dart';
import 'connectivity_service.dart';

class SyncService {
  final _db = LocalDatabase();
  final _api = ApiService();
  final _connectivity = ConnectivityService();

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  /// Synchronise toutes les operations en attente vers le serveur
  Future<SyncResult> syncAll() async {
    if (_isSyncing) return SyncResult(synced: 0, failed: 0, message: 'Sync deja en cours');
    if (!_connectivity.isOnline) return SyncResult(synced: 0, failed: 0, message: 'Pas de connexion internet');

    _isSyncing = true;
    int synced = 0;
    int failed = 0;

    try {
      // 1. Sync operations (depots/retraits)
      final pendingOps = await _db.getPendingOperations();
      for (final op in pendingOps) {
        try {
          final endpoint = op.type == 'DEPOSIT' ? '/transactions/deposit' : '/transactions/withdrawal';
          final data = op.type == 'DEPOSIT'
              ? {'toAccountId': op.accountId, 'amount': op.amount, 'description': op.description ?? 'Collecte agent terrain'}
              : {'fromAccountId': op.accountId, 'amount': op.amount, 'description': op.description ?? 'Retrait agent terrain'};

          final response = await _api.post(endpoint, data: data);
          final ref = response.data['reference'] ?? '';

          await _db.updateOperationStatus(op.localId!, 'SYNCED', serverReference: ref);
          synced++;
        } catch (e) {
          await _db.updateOperationStatus(op.localId!, 'FAILED', errorMessage: e.toString());
          failed++;
        }
      }

      // 2. Sync enquetes
      final pendingSurveys = await _db.getPendingSurveys();
      for (final survey in pendingSurveys) {
        try {
          await _api.post('/surveys/responses', data: {
            'templateId': survey.templateId,
            'clientId': survey.clientId,
            'clientName': survey.clientName,
            'answers': survey.answers,
            'latitude': survey.latitude,
            'longitude': survey.longitude,
            'submittedAt': survey.createdAt,
          });
          await _db.updateSurveyStatus(survey.localId!, 'SYNCED');
          synced++;
        } catch (e) {
          await _db.updateSurveyStatus(survey.localId!, 'FAILED');
          failed++;
          debugPrint('[SYNC] Echec enquete ${survey.templateTitle}: $e');
        }
      }

      // 3. Sync nouveaux clients
      final pendingClients = await _db.getPendingClients();
      for (final client in pendingClients) {
        try {
          final agentData = await _api.get('/auth/me');
          final agencyId = agentData.data['agencyId'];

          final response = await _api.post('/clients', data: {
            'clientType': 'PHYSIQUE',
            'firstName': client.firstName,
            'lastName': client.lastName,
            'phone': client.phone,
            'city': client.city ?? 'Non renseigne',
            'region': client.region ?? 'Non renseigne',
            'address': client.address ?? 'Non renseigne',
            'idDocumentType': client.idDocumentType ?? 'CNI',
            'idDocumentNumber': client.idDocumentNumber ?? '',
            'agencyId': agencyId,
          });

          await _db.updateClientStatus(
            client.localId!,
            'SYNCED',
            serverId: response.data['id'],
            clientNumber: response.data['clientNumber'],
          );
          synced++;
        } catch (e) {
          failed++;
          debugPrint('[SYNC] Echec client ${client.fullName}: $e');
        }
      }
    } finally {
      _isSyncing = false;
    }

    return SyncResult(synced: synced, failed: failed);
  }

  /// Telecharge la liste des clients du serveur vers le cache local
  Future<int> downloadClients() async {
    if (!_connectivity.isOnline) return 0;

    try {
      final response = await _api.get('/clients', params: {'limit': 1000});
      final list = response.data is List ? response.data : (response.data['data'] ?? []);

      final clients = (list as List).map((c) {
        final accounts = c['accounts'] as List? ?? [];
        final firstAccount = accounts.isNotEmpty ? accounts.first : null;

        return {
          'id': c['id'],
          'clientNumber': c['clientNumber'] ?? '',
          'firstName': c['firstName'] ?? '',
          'lastName': c['lastName'] ?? '',
          'raisonSociale': c['raisonSociale'] ?? '',
          'phone': c['phone'] ?? '',
          'clientType': c['clientType'] ?? 'PHYSIQUE',
          'qrCode': c['qrCode'] ?? '',
          'accountId': firstAccount?['id'] ?? '',
          'accountNumber': firstAccount?['accountNumber'] ?? '',
          'accountBalance': (firstAccount?['balance'] as num?)?.toDouble() ?? 0,
          'updatedAt': DateTime.now().toIso8601String(),
        };
      }).toList();

      await _db.cacheClients(clients);
      return clients.length;
    } catch (e) {
      debugPrint('[SYNC] Echec telechargement clients: $e');
      return 0;
    }
  }
}

class SyncResult {
  final int synced;
  final int failed;
  final String? message;

  SyncResult({required this.synced, required this.failed, this.message});
}
