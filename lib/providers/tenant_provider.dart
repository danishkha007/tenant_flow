import 'package:flutter/material.dart';
import '../models/tenant.dart';
import '../services/storage_service.dart';
import '../services/calculation_service.dart';

class TenantProvider with ChangeNotifier {
  List<Tenant> _tenants = [];
  final StorageService _storageService = StorageService();

  List<Tenant> get tenants => _tenants;

  Future<void> loadTenants() async {
    try {
      final data = await _storageService.readData('tenants.json');
      _tenants = data.map((json) => Tenant.fromJson(json)).toList();
      notifyListeners();
    } catch (e) {
      print('Error loading tenants: $e');
      _tenants = [];
      notifyListeners();
    }
  }

  Future<void> addTenant(Tenant tenant) async {
    try {
      _tenants.add(tenant);
      await _saveTenants();
      notifyListeners();
    } catch (e) {
      print('Error adding tenant: $e');
      rethrow;
    }
  }

  Future<void> updateTenant(Tenant tenant) async {
    try {
      final index = _tenants.indexWhere((t) => t.id == tenant.id);
      if (index != -1) {
        _tenants[index] = tenant;
        await _saveTenants();
        notifyListeners();
      }
    } catch (e) {
      print('Error updating tenant: $e');
      rethrow;
    }
  }

  Future<void> deleteTenant(String tenantId) async {
    try {
      _tenants.removeWhere((tenant) => tenant.id == tenantId);
      await _saveTenants();
      notifyListeners();
    } catch (e) {
      print('Error deleting tenant: $e');
      rethrow;
    }
  }

  Future<void> _saveTenants() async {
    try {
      final jsonData = _tenants.map((tenant) => tenant.toJson()).toList();
      await _storageService.writeData('tenants.json', jsonData);
    } catch (e) {
      print('Error saving tenants: $e');
      rethrow;
    }
  }

  Tenant? getTenantById(String tenantId) {
    try {
      return _tenants.firstWhere((tenant) => tenant.id == tenantId);
    } catch (e) {
      print('Tenant not found with ID: $tenantId');
      return null;
    }
  }

  List<Tenant> getActiveTenants() {
    return _tenants.where((tenant) => tenant.status == 'active').toList();
  }

  // Calculate total pending amount across all tenants
  double getTotalPendingAmount() {
    try {
      return _tenants
          .where((tenant) => tenant.pendingAmount != null)
          .fold(0.0, (sum, tenant) => sum + (tenant.pendingAmount ?? 0.0));
    } catch (e) {
      print('Error calculating total pending amount: $e');
      return 0.0;
    }
  }

  // Get tenants with pending amounts
  List<Tenant> getTenantsWithPendingAmount() {
    return _tenants
        .where((tenant) =>
    tenant.pendingAmount != null && tenant.pendingAmount! > 0)
        .toList();
  }

  // Update tenant's current rent based on move-in date
  Future<void> updateTenantCurrentRent(String tenantId) async {
    try {
      final index = _tenants.indexWhere((t) => t.id == tenantId);
      if (index != -1) {
        final tenant = _tenants[index];
        final updatedRent = CalculationService.calculateCurrentRent(
          tenant.baseRent,
          tenant.moveInDate,
        );

        final updatedTenant = Tenant(
          id: tenant.id,
          name: tenant.name,
          phone: tenant.phone,
          email: tenant.email,
          roomNumber: tenant.roomNumber,
          baseRent: tenant.baseRent,
          moveInDate: tenant.moveInDate,
          billingDate: tenant.billingDate,
          currentRent: updatedRent,
          status: tenant.status,
          lastElectricityReading: tenant.lastElectricityReading,
          pendingAmount: tenant.pendingAmount,
        );

        await updateTenant(updatedTenant);
      }
    } catch (e) {
      print('Error updating tenant current rent: $e');
    }
  }

  // Update all tenants' current rent (useful for yearly updates)
  Future<void> updateAllTenantRents() async {
    try {
      for (var tenant in _tenants) {
        await updateTenantCurrentRent(tenant.id);
      }
    } catch (e) {
      print('Error updating all tenant rents: $e');
    }
  }
}