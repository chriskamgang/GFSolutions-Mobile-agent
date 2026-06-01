import 'package:flutter/material.dart';
import '../models/agent.dart';
import '../models/callbox_info.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

enum UserType { agent, callbox }

class AuthProvider extends ChangeNotifier {
  final _api = ApiService();

  Agent? _agent;
  CallboxInfo? _callbox;
  UserType _userType = UserType.agent;
  bool _isAuthenticated = false;
  bool _isInitialized = false;
  bool _hasPinSet = false;

  Agent? get agent => _agent;
  CallboxInfo? get callbox => _callbox;
  UserType get userType => _userType;
  bool get isAgent => _userType == UserType.agent;
  bool get isCallbox => _userType == UserType.callbox;
  bool get isAuthenticated => _isAuthenticated;
  bool get isInitialized => _isInitialized;
  bool get hasPinSet => _hasPinSet;

  Future<void> init() async {
    final token = await StorageService.getToken();
    final typeStr = await StorageService.getUserType();
    final pin = await StorageService.getPin();
    _hasPinSet = pin != null;

    if (token != null) {
      if (typeStr == 'CALLBOX') {
        final savedCallbox = await StorageService.getCallbox();
        if (savedCallbox != null) {
          _callbox = savedCallbox;
          _userType = UserType.callbox;
          _isAuthenticated = true;
        }
      } else {
        final savedAgent = await StorageService.getAgent();
        if (savedAgent != null) {
          _agent = savedAgent;
          _userType = UserType.agent;
          _isAuthenticated = true;
        }
      }
    }
    _isInitialized = true;
    notifyListeners();
  }

  // ==================== AGENT LOGIN ====================

  Future<void> login(String email, String password) async {
    final response = await _api.post('/auth/login', data: {
      'email': email,
      'password': password,
    });

    final data = response.data;
    final token = data['access_token'];
    final user = data['user'];

    final role = user['role'] ?? '';
    if (role != 'AGENT_TERRAIN' && role != 'SUPER_ADMIN' && role != 'CAISSIER' && role != 'DIRECTEUR_AGENCE') {
      throw Exception('Acces refuse. Cette application est reservee aux agents de terrain.');
    }

    _agent = Agent.fromJson(user);
    _userType = UserType.agent;
    await StorageService.saveToken(token);
    await StorageService.saveAgent(_agent!);
    await StorageService.saveUserType('AGENT');
    _isAuthenticated = true;
    notifyListeners();
  }

  // ==================== CALLBOX LOGIN ====================

  Future<void> loginCallbox(String phone, String password) async {
    final response = await _api.post('/callbox/login', data: {
      'phone': phone,
      'password': password,
    });

    final data = response.data;
    final token = data['access_token'];
    final callboxData = data['callbox'];

    _callbox = CallboxInfo.fromJson(callboxData);
    _userType = UserType.callbox;
    await StorageService.saveToken(token);
    await StorageService.saveCallbox(_callbox!);
    await StorageService.saveUserType('CALLBOX');
    _isAuthenticated = true;
    notifyListeners();
  }

  // Mettre à jour le float après une transaction
  void updateFloat(double newFloat) {
    if (_callbox != null) {
      _callbox = CallboxInfo(
        id: _callbox!.id,
        callboxNumber: _callbox!.callboxNumber,
        ownerName: _callbox!.ownerName,
        businessName: _callbox!.businessName,
        phone: _callbox!.phone,
        agency: _callbox!.agency,
        agencyId: _callbox!.agencyId,
        float: newFloat,
        commissionsEarned: _callbox!.commissionsEarned,
        status: _callbox!.status,
      );
      StorageService.saveCallbox(_callbox!);
      notifyListeners();
    }
  }

  // ==================== COMMUN ====================

  Future<void> setPin(String pin) async {
    await StorageService.savePin(pin);
    _hasPinSet = true;
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    final savedPin = await StorageService.getPin();
    return savedPin == pin;
  }

  Future<void> logout() async {
    try {
      if (_userType == UserType.agent) {
        await _api.post('/auth/logout');
      }
    } catch (_) {}
    await StorageService.clearAll();
    _agent = null;
    _callbox = null;
    _isAuthenticated = false;
    _hasPinSet = false;
    _userType = UserType.agent;
    notifyListeners();
  }
}
