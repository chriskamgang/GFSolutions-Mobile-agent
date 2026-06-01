import 'package:flutter/material.dart';
import '../services/sync_service.dart';
import '../services/connectivity_service.dart';
import '../db/local_database.dart';

class SyncProvider extends ChangeNotifier {
  final _syncService = SyncService();
  final _connectivity = ConnectivityService();
  final _db = LocalDatabase();

  bool _isSyncing = false;
  bool _isOnline = true;
  int _pendingCount = 0;
  int _cachedClientCount = 0;
  String? _lastSyncMessage;

  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  int get pendingCount => _pendingCount;
  int get cachedClientCount => _cachedClientCount;
  String? get lastSyncMessage => _lastSyncMessage;

  Future<void> init() async {
    _isOnline = _connectivity.isOnline;
    _connectivity.onStatusChange.listen((online) {
      _isOnline = online;
      notifyListeners();
    });
    await refreshCounts();
  }

  Future<void> refreshCounts() async {
    final pendingOps = await _db.getPendingOperations();
    final pendingClients = await _db.getPendingClients();
    _pendingCount = pendingOps.length + pendingClients.length;
    _cachedClientCount = await _db.getCachedClientCount();
    notifyListeners();
  }

  Future<SyncResult> syncNow() async {
    _isSyncing = true;
    notifyListeners();

    final result = await _syncService.syncAll();

    _lastSyncMessage = result.message ?? '${result.synced} synchronise(s), ${result.failed} echec(s)';
    _isSyncing = false;
    await refreshCounts();
    return result;
  }

  Future<int> downloadClients() async {
    _isSyncing = true;
    notifyListeners();

    final count = await _syncService.downloadClients();

    _cachedClientCount = await _db.getCachedClientCount();
    _isSyncing = false;
    _lastSyncMessage = '$count clients telecharges';
    notifyListeners();
    return count;
  }
}
