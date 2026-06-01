import 'package:flutter/material.dart';
import '../db/local_database.dart';
import '../models/cash_session.dart';

class CashProvider extends ChangeNotifier {
  final _db = LocalDatabase();

  CashSession? _currentSession;
  Map<String, dynamic> _todaySummary = {};

  CashSession? get currentSession => _currentSession;
  bool get hasOpenSession => _currentSession != null;
  Map<String, dynamic> get todaySummary => _todaySummary;

  Future<void> init() async {
    _currentSession = await _db.getOpenSession();
    _todaySummary = await _db.getTodaySummary();
    notifyListeners();
  }

  Future<void> openSession(double openingBalance) async {
    final id = await _db.openCashSession(openingBalance);
    _currentSession = CashSession(localId: id, openingBalance: openingBalance);
    notifyListeners();
  }

  Future<void> recordOperation(String type, double amount) async {
    if (_currentSession == null) return;
    await _db.updateSessionTotals(_currentSession!.localId!, type, amount);
    _currentSession = await _db.getOpenSession();
    _todaySummary = await _db.getTodaySummary();
    notifyListeners();
  }

  Future<void> closeSession() async {
    if (_currentSession == null) return;
    await _db.closeCashSession(_currentSession!.localId!);
    _currentSession = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    _currentSession = await _db.getOpenSession();
    _todaySummary = await _db.getTodaySummary();
    notifyListeners();
  }
}
