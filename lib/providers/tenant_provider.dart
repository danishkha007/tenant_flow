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

  // FIXED: Enhanced consolidated amounts calculation with proper arrear handling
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

      // CRITICAL FIX: Exclude arrear_settled bills from total billed amount
      // Only count bills that were actually charged to the tenant directly
      final effectiveBills = tenantBills.where((b) => b.status != 'arrear_settled').toList();

      final totalBilledAmount = effectiveBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
      final totalPaidAmount = tenantPayments.fold(0.0, (double sum, payment) => sum + payment.amount);

      // FIXED: Calculate outstanding excluding bills settled as arrears
      final totalOutstandingAmount = tenantBills
          .where((b) => b.status != 'paid' && b.status != 'arrear_settled')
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
      print('  FIXED Total Billed (excluding arrear_settled): ₹${totalBilledAmount.toStringAsFixed(0)}');
      print('  Total Paid: ₹${totalPaidAmount.toStringAsFixed(0)}');
      print('  Outstanding: ₹${totalOutstandingAmount.toStringAsFixed(0)}');

      // FIXED: Log bill status breakdown
      final paidBills = tenantBills.where((b) => b.status == 'paid').length;
      final pendingBills = tenantBills.where((b) => b.status == 'pending').length;
      final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').length;
      print('  Bill Status: ${paidBills} paid, ${pendingBills} pending, ${arrearSettledBills} arrear-settled (excluded from total)');
      print('  Payment Rate: ${totalBilledAmount > 0 ? ((totalPaidAmount / totalBilledAmount) * 100).toStringAsFixed(1) : 0}%');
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

  // FIXED: Get tenants with outstanding amounts (excluding arrear-settled bills)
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

  // FIXED: Calculate totals excluding arrear-settled bills
  double getTotalOutstandingAmount() {
    return _tenants.fold(0.0, (sum, tenant) => sum + tenant.totalOutstandingAmount);
  }

  // FIXED: Only count effective bills (excluding arrear_settled)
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

  // FIXED: Enhanced payment performance summary with arrear settlement tracking
  Map<String, dynamic> getTenantPaymentPerformance(String tenantId, List<Bill> allBills, List<Payment> allPayments) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
    final tenantPayments = allPayments.where((p) => p.tenantId == tenantId && p.status == 'confirmed').toList();

    // Calculate on-time payments
    int onTimePayments = 0;
    int latePayments = 0;
    int arrearSettlements = 0;

    for (final bill in tenantBills.where((b) => b.status == 'paid')) {
      if (bill.paymentDate != null && bill.paymentDate!.isBefore(bill.dueDate.add(Duration(days: 1)))) {
        onTimePayments++;
      } else {
        latePayments++;
      }
    }

    // Count bills settled as arrears
    arrearSettlements = tenantBills.where((b) => b.status == 'arrear_settled').length;

    final totalPaidBills = onTimePayments + latePayments;
    final onTimePercentage = totalPaidBills > 0 ? (onTimePayments / totalPaidBills) * 100 : 0.0;

    return {
      'onTimePayments': onTimePayments,
      'latePayments': latePayments,
      'arrearSettlements': arrearSettlements,
      'onTimePercentage': onTimePercentage,
      'averagePaymentDelay': _calculateAveragePaymentDelay(tenantBills),
      'paymentConsistency': _calculatePaymentConsistency(tenantPayments),
      'totalSettledBills': totalPaidBills + arrearSettlements,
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

  // ADDED: Get tenant summary with arrear settlement details
  Map<String, dynamic> getTenantArrearSummary(String tenantId, List<Bill> allBills) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();

    final pendingBills = tenantBills.where((b) => b.status == 'pending' || b.status == 'partial').toList();
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').toList();
    final billsWithArrears = tenantBills.where((b) => b.includesArrears).toList();

    return {
      'currentPendingBills': pendingBills.length,
      'currentPendingAmount': pendingBills.fold(0.0, (double sum, b) => sum + (b.remainingAmount ?? b.totalAmount)),
      'arrearSettledBills': arrearSettledBills.length,
      'arrearSettledAmount': arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
      'billsIncludingArrears': billsWithArrears.length,
      'arrearSettlementDetails': arrearSettledBills.map((b) => {
        'billMonth': b.billMonth,
        'amount': b.totalAmount,
        'settledBy': b.arrearSettledByBillId,
        'settledDate': b.arrearSettledDate?.toString(),
      }).toList(),
    };
  }

  // FIXED: Get tenant billing efficiency metrics with correct calculations
  Map<String, dynamic> getTenantBillingEfficiency(String tenantId, List<Bill> allBills) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();

    final totalBills = tenantBills.length;
    final regularPaidBills = tenantBills.where((b) => b.status == 'paid').length;
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').length;
    final totalSettledBills = regularPaidBills + arrearSettledBills;

    final settlementEfficiency = totalBills > 0 ? (totalSettledBills / totalBills) * 100 : 0.0;
    final arrearConsolidationRate = totalSettledBills > 0 ? (arrearSettledBills / totalSettledBills) * 100 : 0.0;

    // FIXED: Calculate effective bill amounts (excluding double counting)
    final effectiveBills = tenantBills.where((b) => b.status != 'arrear_settled').toList();
    final effectiveBilledAmount = effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount);
    final totalPaidAmount = tenantBills.where((b) => b.status == 'paid').fold(0.0, (double sum, b) => sum + (b.paidAmount ?? b.totalAmount));

    return {
      'totalBills': totalBills,
      'regularPaidBills': regularPaidBills,
      'arrearSettledBills': arrearSettledBills,
      'settlementEfficiency': settlementEfficiency,
      'arrearConsolidationRate': arrearConsolidationRate,
      'pendingBillsCount': tenantBills.where((b) => b.status == 'pending' || b.status == 'partial').length,
      'effectiveBilledAmount': effectiveBilledAmount, // FIXED: Excluding arrear_settled bills
      'totalPaidAmount': totalPaidAmount,
      'actualPaymentRate': effectiveBilledAmount > 0 ? (totalPaidAmount / effectiveBilledAmount) * 100 : 0.0,
    };
  }

  // ADDED: Get comprehensive financial summary for a tenant
  Map<String, dynamic> getTenantFinancialSummary(String tenantId, List<Bill> allBills, List<Payment> allPayments) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
    final tenantPayments = allPayments.where((p) => p.tenantId == tenantId && p.status == 'confirmed').toList();

    // Separate bills by status
    final paidBills = tenantBills.where((b) => b.status == 'paid').toList();
    final pendingBills = tenantBills.where((b) => b.status == 'pending' || b.status == 'partial').toList();
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').toList();
    final effectiveBills = tenantBills.where((b) => b.status != 'arrear_settled').toList();

    // Calculate amounts
    final totalGeneratedAmount = tenantBills.fold(0.0, (double sum, b) => sum + b.totalAmount);
    final effectiveBilledAmount = effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount);
    final totalPaidAmount = tenantPayments.fold(0.0, (double sum, p) => sum + p.amount);
    final outstandingAmount = pendingBills.fold(0.0, (double sum, b) => sum + (b.remainingAmount ?? b.totalAmount));
    final arrearSettledAmount = arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount);

    return {
      'billCounts': {
        'total': tenantBills.length,
        'paid': paidBills.length,
        'pending': pendingBills.length,
        'arrearSettled': arrearSettledBills.length,
        'effective': effectiveBills.length,
      },
      'amounts': {
        'totalGenerated': totalGeneratedAmount, // All bills including arrear_settled
        'effectiveBilled': effectiveBilledAmount, // Excluding arrear_settled (what tenant actually owes)
        'totalPaid': totalPaidAmount,
        'outstanding': outstandingAmount,
        'arrearSettled': arrearSettledAmount, // Amount settled through arrear consolidation
      },
      'percentages': {
        'paymentRate': effectiveBilledAmount > 0 ? (totalPaidAmount / effectiveBilledAmount) * 100 : 0.0,
        'settlementEfficiency': tenantBills.isNotEmpty ? ((paidBills.length + arrearSettledBills.length) / tenantBills.length) * 100 : 0.0,
        'arrearConsolidationRate': (paidBills.length + arrearSettledBills.length) > 0 ? (arrearSettledBills.length / (paidBills.length + arrearSettledBills.length)) * 100 : 0.0,
      }
    };
  }
}