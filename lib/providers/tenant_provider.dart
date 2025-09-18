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

  // FIXED: Update tenant's last electricity reading when bill is generated
  Future<void> updateTenantElectricityReading(String tenantId, double currentReading) async {
    try {
      final index = _tenants.indexWhere((t) => t.id == tenantId);
      if (index != -1) {
        final tenant = _tenants[index];
        final updatedTenant = tenant.copyWith(
          lastElectricityReading: currentReading,
        );
        _tenants[index] = updatedTenant;
        await _saveTenants();
        notifyListeners();
        print('✅ Updated electricity reading for ${tenant.name}: ${tenant.lastElectricityReading} → $currentReading');
      }
    } catch (e) {
      print('Error updating tenant electricity reading: $e');
    }
  }

  // CRITICAL FIX: Enhanced consolidated amounts calculation with COMPLETE inflation prevention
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

      // CRITICAL FIX: Only count bills that actually contribute to totals (prevent inflation)
      final effectiveBills = tenantBills.where((b) => !b.shouldExcludeFromTotals).toList();
      final totalBilledAmount = effectiveBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
      final totalPaidAmount = tenantPayments.fold(0.0, (double sum, payment) => sum + payment.amount);

      // CRITICAL FIX: Calculate outstanding using actualOutstandingAmount (prevents inflation)
      final totalOutstandingAmount = tenantBills
          .fold(0.0, (double sum, bill) => sum + bill.actualOutstandingAmount);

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

      print('🔄 Updated consolidated amounts for tenant ${tenant.name}:');
      print('  CORRECTED Total Billed (effective): ₹${totalBilledAmount.toStringAsFixed(0)}');
      print('  Total Paid: ₹${totalPaidAmount.toStringAsFixed(0)}');
      print('  CORRECTED Outstanding: ₹${totalOutstandingAmount.toStringAsFixed(0)}');

      // CRITICAL: Log bill status breakdown with new statuses
      final paidBills = tenantBills.where((b) => b.status == 'paid').length;
      final pendingBills = tenantBills.where((b) => b.status == 'pending').length;
      final partialBills = tenantBills.where((b) => b.status == 'partial').length;
      final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').length;
      final arrearIncludedBills = tenantBills.where((b) => b.status == 'arrear_included').length;
      final excludedBills = tenantBills.where((b) => b.shouldExcludeFromTotals).length;

      print('  📊 Bill Status Breakdown:');
      print('     - ${paidBills} paid, ${pendingBills} pending, ${partialBills} partial');
      print('     - ${arrearSettledBills} arrear-settled, ${arrearIncludedBills} arrear-included');
      print('     - ${excludedBills} excluded from totals (prevents inflation)');
      print('     - Effective Bills: ${effectiveBills.length} / ${tenantBills.length} total');
      print('  💰 Payment Rate: ${totalBilledAmount > 0 ? ((totalPaidAmount / totalBilledAmount) * 100).toStringAsFixed(1) : 0}%');

      // CRITICAL: Show inflation prevention in action
      final totalGeneratedAmount = tenantBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
      final inflationPrevented = totalGeneratedAmount - totalBilledAmount;
      if (inflationPrevented > 0) {
        print('  🛡️ INFLATION PREVENTED: ₹${inflationPrevented.toStringAsFixed(0)} (${((inflationPrevented / totalGeneratedAmount) * 100).toStringAsFixed(1)}%)');
      }
    } catch (e) {
      print('❌ Error updating tenant consolidated amounts: $e');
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

  // CRITICAL FIX: Get tenants with outstanding amounts (using corrected amounts)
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

  // CRITICAL FIX: Calculate totals using corrected amounts (prevents inflation)
  double getTotalOutstandingAmount() {
    return _tenants.fold(0.0, (sum, tenant) => sum + tenant.totalOutstandingAmount);
  }

  // CRITICAL FIX: Only count effective bills (prevents inflation)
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

  // CRITICAL FIX: Enhanced payment performance summary with complete arrear tracking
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

    // CRITICAL NEW: Count bills included as arrears in other bills
    final arrearIncluded = tenantBills.where((b) => b.status == 'arrear_included').length;

    final totalPaidBills = onTimePayments + latePayments;
    final onTimePercentage = totalPaidBills > 0 ? (onTimePayments / totalPaidBills) * 100 : 0.0;

    return {
      'onTimePayments': onTimePayments,
      'latePayments': latePayments,
      'arrearSettlements': arrearSettlements,
      'arrearIncluded': arrearIncluded, // CRITICAL NEW: Track inflation prevention
      'onTimePercentage': onTimePercentage,
      'averagePaymentDelay': _calculateAveragePaymentDelay(tenantBills),
      'paymentConsistency': _calculatePaymentConsistency(tenantPayments),
      'totalSettledBills': totalPaidBills + arrearSettlements,
      'effectiveHandling': totalPaidBills + arrearSettlements + arrearIncluded, // CRITICAL: All handled bills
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

  // CRITICAL FIX: Get tenant summary with complete arrear tracking including arrear_included
  Map<String, dynamic> getTenantArrearSummary(String tenantId, List<Bill> allBills) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
    final pendingBills = tenantBills.where((b) => b.status == 'pending' || b.status == 'partial').toList();
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').toList();
    final arrearIncludedBills = tenantBills.where((b) => b.status == 'arrear_included').toList(); // CRITICAL NEW
    final billsWithArrears = tenantBills.where((b) => b.includesArrears).toList();

    return {
      'currentPendingBills': pendingBills.length,
      'currentPendingAmount': pendingBills.fold(0.0, (double sum, b) => sum + b.actualOutstandingAmount), // CRITICAL FIX
      'arrearSettledBills': arrearSettledBills.length,
      'arrearSettledAmount': arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
      // CRITICAL NEW: Track arrear_included bills
      'arrearIncludedBills': arrearIncludedBills.length,
      'arrearIncludedAmount': arrearIncludedBills.fold(0.0, (double sum, b) => sum + (b.arrearIncludedAmount ?? b.totalAmount)),
      'billsIncludingArrears': billsWithArrears.length,
      'inflationPrevention': {
        'billsExcludedFromTotals': tenantBills.where((b) => b.shouldExcludeFromTotals).length,
        'amountPreventedFromDoubleCount': tenantBills.where((b) => b.shouldExcludeFromTotals).fold(0.0, (double sum, b) => sum + b.totalAmount),
      },
      'arrearSettlementDetails': arrearSettledBills.map((b) => {
        'billMonth': b.billMonth,
        'amount': b.totalAmount,
        'settledBy': b.arrearSettledByBillId,
        'settledDate': b.arrearSettledDate?.toString(),
      }).toList(),
      // CRITICAL NEW: Arrear inclusion details
      'arrearInclusionDetails': arrearIncludedBills.map((b) => {
        'billMonth': b.billMonth,
        'amount': b.arrearIncludedAmount ?? b.totalAmount,
        'includedIn': b.arrearIncludedInBillId,
        'includedDate': b.arrearIncludedDate?.toString(),
      }).toList(),
    };
  }

  // CRITICAL FIX: Get tenant billing efficiency metrics with complete inflation prevention
  Map<String, dynamic> getTenantBillingEfficiency(String tenantId, List<Bill> allBills) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
    final totalBills = tenantBills.length;
    final regularPaidBills = tenantBills.where((b) => b.status == 'paid').length;
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').length;
    final arrearIncludedBills = tenantBills.where((b) => b.status == 'arrear_included').length; // CRITICAL NEW
    final totalHandledBills = regularPaidBills + arrearSettledBills + arrearIncludedBills; // CRITICAL NEW

    final settlementEfficiency = totalBills > 0 ? (totalHandledBills / totalBills) * 100 : 0.0; // CRITICAL FIX
    final arrearConsolidationRate = totalHandledBills > 0 ? ((arrearSettledBills + arrearIncludedBills) / totalHandledBills) * 100 : 0.0; // CRITICAL FIX

    // CRITICAL FIX: Calculate effective bill amounts (preventing inflation)
    final effectiveBills = tenantBills.where((b) => !b.shouldExcludeFromTotals).toList();
    final effectiveBilledAmount = effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount);
    final totalPaidAmount = tenantBills.where((b) => b.status == 'paid').fold(0.0, (double sum, b) => sum + (b.paidAmount ?? b.totalAmount));

    return {
      'totalBills': totalBills,
      'regularPaidBills': regularPaidBills,
      'arrearSettledBills': arrearSettledBills,
      'arrearIncludedBills': arrearIncludedBills, // CRITICAL NEW
      'totalHandledBills': totalHandledBills, // CRITICAL FIX
      'settlementEfficiency': settlementEfficiency, // CRITICAL FIX
      'arrearConsolidationRate': arrearConsolidationRate, // CRITICAL FIX
      'pendingBillsCount': tenantBills.where((b) => b.status == 'pending' || b.status == 'partial').length,
      'effectiveBilledAmount': effectiveBilledAmount, // CRITICAL FIX: Preventing inflation
      'totalPaidAmount': totalPaidAmount,
      'actualPaymentRate': effectiveBilledAmount > 0 ? (totalPaidAmount / effectiveBilledAmount) * 100 : 0.0,
      'inflationPrevention': {
        'effectiveBills': effectiveBills.length,
        'excludedBills': tenantBills.where((b) => b.shouldExcludeFromTotals).length,
        'inflationPrevented': tenantBills.fold(0.0, (double sum, b) => sum + b.totalAmount) - effectiveBilledAmount,
      },
    };
  }

  // CRITICAL FIX: Get comprehensive financial summary with complete inflation prevention
  Map<String, dynamic> getTenantFinancialSummary(String tenantId, List<Bill> allBills, List<Payment> allPayments) {
    final tenantBills = allBills.where((b) => b.tenantId == tenantId).toList();
    final tenantPayments = allPayments.where((p) => p.tenantId == tenantId && p.status == 'confirmed').toList();

    // Separate bills by status (including new statuses)
    final paidBills = tenantBills.where((b) => b.status == 'paid').toList();
    final pendingBills = tenantBills.where((b) => b.status == 'pending' || b.status == 'partial').toList();
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').toList();
    final arrearIncludedBills = tenantBills.where((b) => b.status == 'arrear_included').toList(); // CRITICAL NEW
    final effectiveBills = tenantBills.where((b) => !b.shouldExcludeFromTotals).toList(); // CRITICAL FIX

    // Calculate amounts using corrected logic
    final totalGeneratedAmount = tenantBills.fold(0.0, (double sum, b) => sum + b.totalAmount);
    final effectiveBilledAmount = effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount); // CRITICAL FIX
    final totalPaidAmount = tenantPayments.fold(0.0, (double sum, p) => sum + p.amount);
    final outstandingAmount = tenantBills.fold(0.0, (double sum, b) => sum + b.actualOutstandingAmount); // CRITICAL FIX
    final arrearSettledAmount = arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount);
    final arrearIncludedAmount = arrearIncludedBills.fold(0.0, (double sum, b) => sum + (b.arrearIncludedAmount ?? b.totalAmount)); // CRITICAL NEW

    return {
      'billCounts': {
        'total': tenantBills.length,
        'paid': paidBills.length,
        'pending': pendingBills.length,
        'arrearSettled': arrearSettledBills.length,
        'arrearIncluded': arrearIncludedBills.length, // CRITICAL NEW
        'effective': effectiveBills.length, // CRITICAL: Only bills that count toward totals
      },
      'amounts': {
        'totalGenerated': totalGeneratedAmount, // All bills including excluded ones
        'effectiveBilled': effectiveBilledAmount, // CRITICAL: Only what tenant actually owes (no inflation)
        'totalPaid': totalPaidAmount,
        'outstanding': outstandingAmount, // CRITICAL FIX: Using actualOutstandingAmount
        'arrearSettled': arrearSettledAmount, // Amount settled through arrear consolidation
        'arrearIncluded': arrearIncludedAmount, // CRITICAL NEW: Amount included as arrears elsewhere
      },
      'percentages': {
        'paymentRate': effectiveBilledAmount > 0 ? (totalPaidAmount / effectiveBilledAmount) * 100 : 0.0, // CRITICAL FIX
        'settlementEfficiency': tenantBills.isNotEmpty ? ((paidBills.length + arrearSettledBills.length + arrearIncludedBills.length) / tenantBills.length) * 100 : 0.0, // CRITICAL FIX
        'arrearConsolidationRate': (paidBills.length + arrearSettledBills.length + arrearIncludedBills.length) > 0 ? ((arrearSettledBills.length + arrearIncludedBills.length) / (paidBills.length + arrearSettledBills.length + arrearIncludedBills.length)) * 100 : 0.0, // CRITICAL FIX
      },
      'inflationPrevention': {
        'inflationPrevented': totalGeneratedAmount - effectiveBilledAmount,
        'inflationPreventionRate': totalGeneratedAmount > 0 ? ((totalGeneratedAmount - effectiveBilledAmount) / totalGeneratedAmount) * 100 : 0.0,
        'excludedBills': tenantBills.where((b) => b.shouldExcludeFromTotals).length,
      },
    };
  }

  // CRITICAL NEW: Get dashboard-level inflation prevention summary
  Map<String, dynamic> getInflationPreventionSummary(List<Bill> allBills) {
    final totalBills = allBills.length;
    final effectiveBills = allBills.where((b) => !b.shouldExcludeFromTotals).length;
    final excludedBills = allBills.where((b) => b.shouldExcludeFromTotals).length;

    final totalGeneratedAmount = allBills.fold(0.0, (double sum, b) => sum + b.totalAmount);
    final effectiveBilledAmount = allBills.where((b) => !b.shouldExcludeFromTotals).fold(0.0, (double sum, b) => sum + b.totalAmount);
    final inflationPrevented = totalGeneratedAmount - effectiveBilledAmount;

    final arrearSettledBills = allBills.where((b) => b.status == 'arrear_settled').length;
    final arrearIncludedBills = allBills.where((b) => b.status == 'arrear_included').length;

    return {
      'system': {
        'totalBillsGenerated': totalBills,
        'effectiveBills': effectiveBills,
        'excludedBills': excludedBills,
        'exclusionRate': totalBills > 0 ? (excludedBills / totalBills) * 100 : 0.0,
      },
      'amounts': {
        'totalGenerated': totalGeneratedAmount,
        'effectiveBilled': effectiveBilledAmount,
        'inflationPrevented': inflationPrevented,
        'inflationPreventionRate': totalGeneratedAmount > 0 ? (inflationPrevented / totalGeneratedAmount) * 100 : 0.0,
      },
      'mechanisms': {
        'arrearSettledBills': arrearSettledBills,
        'arrearIncludedBills': arrearIncludedBills,
        'totalInflationPreventionMechanisms': arrearSettledBills + arrearIncludedBills,
      },
    };
  }
}