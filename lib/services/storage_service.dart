import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/agent.dart';
import '../models/callbox_info.dart';

class StorageService {
  static const _storage = FlutterSecureStorage();

  static Future<void> saveToken(String token) => _storage.write(key: 'token', value: token);
  static Future<String?> getToken() => _storage.read(key: 'token');
  static Future<void> deleteToken() => _storage.delete(key: 'token');

  static Future<void> saveAgent(Agent agent) => _storage.write(key: 'agent', value: jsonEncode(agent.toJson()));
  static Future<Agent?> getAgent() async {
    final data = await _storage.read(key: 'agent');
    if (data == null) return null;
    return Agent.fromJson(jsonDecode(data));
  }

  static Future<void> saveCallbox(CallboxInfo callbox) =>
      _storage.write(key: 'callbox', value: jsonEncode(callbox.toJson()));
  static Future<CallboxInfo?> getCallbox() async {
    final data = await _storage.read(key: 'callbox');
    if (data == null) return null;
    return CallboxInfo.fromJson(jsonDecode(data));
  }

  /// 'AGENT' ou 'CALLBOX'
  static Future<void> saveUserType(String type) => _storage.write(key: 'user_type', value: type);
  static Future<String?> getUserType() => _storage.read(key: 'user_type');

  static Future<void> savePin(String pin) => _storage.write(key: 'pin', value: pin);
  static Future<String?> getPin() => _storage.read(key: 'pin');

  static Future<void> clearAll() => _storage.deleteAll();
}
