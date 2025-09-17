import 'package:flutter/material.dart';
import '../models/bill.dart';
import '../models/tenant.dart';
import '../models/payment.dart';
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

  // Update tenant's consolidated amounts based on bills and payments
  Future<void> updateTenantConsolidatedAmounts(
      String tenantId,
      List<Bill> allBills,
      List<Payment> allPayments,
      ) async {
    try {
      final tenantIndex = _tenants.indexWhere((t) => t.id == tenantId);
      if (tenantIndex == -1) return;

      final tenant = _tenants[tenantIndex];

      // Calculate consolidated amounts
      final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
      final tenantPayments = allPayments.where((p) => p.tenantId == tenantId && p.status == 'confirmed').toList();

      final totalBilledAmount = tenantBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
      final totalPaidAmount = tenantPayments.fold(0.0, (double sum, payment) => sum + payment.amount);
      final totalOutstandingAmount = tenantBills
          .where((b) => b.status != 'paid')
          .fold(0.0, (double sum, bill) => sum + (bill.remainingAmount ?? bill.totalAmount));

      // Find last payment and bill dates
      DateTime? lastPaymentDate;
      DateTime? lastBillDate;

      if (tenantPayments.isNotEmpty) {
        tenantPayments.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
        lastPaymentDate = tenantPayments.first.paymentDate;
      }

      if (tenantBills.isNotEmpty) {
        tenantBills.sort((a, b) => b.generatedDate.compareTo(a.generatedDate));
        lastBillDate = tenantBills.first.generatedDate;
      }

      // Update tenant with consolidated amounts
      final updatedTenant = tenant.copyWith(
        totalBilledAmount: totalBilledAmount,
        totalPaidAmount: totalPaidAmount,
        totalOutstandingAmount: totalOutstandingAmount,
        lastPaymentDate: lastPaymentDate,
        lastBillDate: lastBillDate,
        // Keep existing pending amount logic for backward compatibility
        pendingAmount: totalOutstandingAmount > 0 ? totalOutstandingAmount : null,
      );

      _tenants[tenantIndex] = updatedTenant;
      await _saveTenants();
      notifyListeners();

      print('Updated consolidated amounts for tenant ${tenant.name}:');
      print('  Total Billed: ₹${totalBilledAmount.toStringAsFixed(0)}');
      print('  Total Paid: ₹${totalPaidAmount.toStringAsFixed(0)}');
      print('  Outstanding: ₹${totalOutstandingAmount.toStringAsFixed(0)}');
    } catch (e) {
      print('Error updating tenant consolidated amounts: $e');
    }
  }

  // Update all tenants' consolidated amounts
  Future<void> updateAllTenantsConsolidatedAmounts(
      List<Bill> allBills,
      List<Payment> allPayments,
      ) async {
    try {
      for (final tenant in _tenants) {
        await updateTenantConsolidatedAmounts(tenant.id, allBills, allPayments);
      }
    } catch (e) {
      print('Error updating all tenants consolidated amounts: $e');
    }
  }

  // Get tenant summary with detailed breakdown
  // TenantSummary getTenantSummary(String tenantId, List<Bill> allBills, List<Payment> allPayments) {
  //   final tenant = getTenantById(tenantId);
  //   if (tenant == null) {
  //     throw Exception('Tenant not found');
  //   }
  //
  //   final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
  //   final tenantPayments = allPayments.where((p) => p.tenantId == tenantId && p.status == 'confirmed').toList();
  //
  //   // Calculate bill statistics
  //   final totalBills = tenantBills.length;
  //   final paidBills = tenantBills.where((b) => b.status == 'paid').length;
  //   final pendingBills = tenantBills.where((b) => b.status == 'pending').length;
  //   final overdueBills = tenantBills.where((b) => b.isOverdue).length;
  //
  //   // Calculate financial amounts
  //   final totalBilled = tenantBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
  //   final totalPaid = tenantPayments.fold(0.0, (double sum, payment) => sum + payment.amount);
  //   final outstandingAmount = tenantBills
  //       .where((b) => b.status != 'paid')
  //       .fold(0.0, (double sum, bill) => sum + (bill.remainingAmount ?? bill.totalAmount));
  //
  //   // Calculate advance amount if any
  //   final advanceAmount = totalPaid > totalBilled ? totalPaid - totalBilled : 0.0;
  //
  //   // Find next due date
  //   final unpaidBills = tenantBills.where((b) => b.status != 'paid').toList();
  //   DateTime? nextDueDate;
  //   if (unpaidBills.isNotEmpty) {
  //     unpaidBills.sort((a, b) => a.dueDate.compareTo(b.dueDate));
  //     nextDueDate = unpaidBills.first.dueDate;
  //   }
  //
  //   return TenantSummary(
  //     tenantId: tenantId,
  //     tenantName: tenant.name,
  //     roomNumber: tenant.roomNumber,
  //     totalBilled: totalBilled,
  //     totalPaid: totalPaid,
  //     outstandingAmount: outstandingAmount,
  //     advanceAmount: advanceAmount,
  //     totalBills: totalBills,
  //     paidBills: paidBills,
  //     pendingBills: pendingBills,
  //     overdueBills: overdueBills,
  //     lastPaymentDate: tenantPayments.isNotEmpty
  //         ? tenantPayments.map((p) => p.paymentDate).reduce((a, b) => a.isAfter(b) ? a : b)
  //         : null,
  //     lastBillDate: tenantBills.isNotEmpty
  //         ? tenantBills.map((b) => b.generatedDate).reduce((a, b) => a.isAfter(b) ? a : b)
  //         : null,
  //     nextDueDate: nextDueDate,
  //   );
  // }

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

  // Get tenants with outstanding amounts
  List<Tenant> getTenantsWithOutstanding() {
    return _tenants
        .where((tenant) => tenant.totalOutstandingAmount > 0)
        .toList();
  }

  // Get tenants with advance payments
  List<Tenant> getTenantsWithAdvance() {
    return _tenants
        .where((tenant) => tenant.totalPaidAmount > tenant.totalBilledAmount)
        .toList();
  }

  // Calculate total outstanding across all tenants
  double getTotalOutstandingAmount() {
    return _tenants.fold(0.0, (sum, tenant) => sum + tenant.totalOutstandingAmount);
  }

  // Calculate total billed amount across all tenants
  double getTotalBilledAmount() {
    return _tenants.fold(0.0, (sum, tenant) => sum + tenant.totalBilledAmount);
  }

  // Calculate total paid amount across all tenants
  double getTotalPaidAmount() {
    return _tenants.fold(0.0, (sum, tenant) => sum + tenant.totalPaidAmount);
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

        final updatedTenant = tenant.copyWith(currentRent: updatedRent);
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

  // Get payment performance summary for a tenant
  Map<String, dynamic> getTenantPaymentPerformance(String tenantId, List<Bill> allBills, List<Payment> allPayments) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
    final tenantPayments = allPayments.where((p) => p.tenantId == tenantId && p.status == 'confirmed').toList();

    // Calculate on-time payments
    int onTimePayments = 0;
    int latePayments = 0;

    for (final bill in tenantBills.where((b) => b.status == 'paid')) {
      if (bill.paymentDate != null && bill.paymentDate!.isBefore(bill.dueDate.add(Duration(days: 1)))) {
        onTimePayments++;
      } else {
        latePayments++;
      }
    }

    final totalPaidBills = onTimePayments + latePayments;
    final onTimePercentage = totalPaidBills > 0 ? (onTimePayments / totalPaidBills) * 100 : 0.0;

    return {
      'onTimePayments': onTimePayments,
      'latePayments': latePayments,
      'onTimePercentage': onTimePercentage,
      'averagePaymentDelay': _calculateAveragePaymentDelay(tenantBills),
      'paymentConsistency': _calculatePaymentConsistency(tenantPayments),
    };
  }

  double _calculateAveragePaymentDelay(List<Bill> bills) {
    final paidBills = bills.where((b) => b.status == 'paid' && b.paymentDate != null).toList();
    if (paidBills.isEmpty) return 0.0;

    int totalDelay = 0;
    for (final bill in paidBills) {
      final delay = bill.paymentDate!.difference(bill.dueDate).inDays;
      if (delay > 0) totalDelay += delay;
    }

    return totalDelay / paidBills.length;
  }

  double _calculatePaymentConsistency(List<Payment> payments) {
    if (payments.length < 2) return 100.0;

    // Calculate consistency based on payment intervals
    payments.sort((a, b) => a.paymentDate.compareTo(b.paymentDate));

    List<int> intervals = [];
    for (int i = 1; i < payments.length; i++) {
      intervals.add(payments[i].paymentDate.difference(payments[i-1].paymentDate).inDays);
    }

    if (intervals.isEmpty) return 100.0;

    // Calculate standard deviation of intervals
    final mean = intervals.fold(0.0, (double a, b) => a + b) / intervals.length;
    final variance = intervals.fold(0.0, (double sum, interval) => sum + ((interval - mean) * (interval - mean))) / intervals.length;
    final standardDeviation = variance > 0 ? variance : 0;

    // Convert to consistency percentage (lower standard deviation = higher consistency)
    return (100.0 - (standardDeviation * 2)).clamp(0.0, 100.0);
  }
}