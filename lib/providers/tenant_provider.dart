import 'package:flutter/material.dart';
import '../models/tenant.dart';
import '../services/storage_service.dart';

class TenantProvider with ChangeNotifier {
  List<Tenant> _tenants = [];
  final StorageService _storageService = StorageService();

  List<Tenant> get tenants => _tenants;

  Future<void> loadTenants() async {
    final data = await _storageService.readData('tenants.json');
    _tenants = data.map((json) => Tenant.fromJson(json)).toList();
    notifyListeners();
  }

  Future<void> addTenant(Tenant tenant) async {
    _tenants.add(tenant);
    await _saveTenants();
    notifyListeners();
  }

  Future<void> updateTenant(Tenant tenant) async {
    final index = _tenants.indexWhere((t) => t.id == tenant.id);
    if (index != -1) {
      _tenants[index] = tenant;
      await _saveTenants();
      notifyListeners();
    }
  }

  Future<void> deleteTenant(String tenantId) async {
    _tenants.removeWhere((tenant) => tenant.id == tenantId);
    await _saveTenants();
    notifyListeners();
  }

  Future<void> _saveTenants() async {
    final jsonData = _tenants.map((tenant) => tenant.toJson()).toList();
    await _storageService.writeData('tenants.json', jsonData);
  }

  Tenant? getTenantById(String tenantId) {
    try {
      return _tenants.firstWhere((tenant) => tenant.id == tenantId);
    } catch (e) {
      return null;
    }
  }

  List<Tenant> getActiveTenants() {
    return _tenants.where((tenant) => tenant.status == 'active').toList();
  }
}