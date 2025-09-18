import 'package:flutter/material.dart';
import '../models/bill.dart';
import '../models/payment.dart';
import '../services/storage_service.dart';
import '../services/calculation_service.dart';
import 'payment_provider.dart';

class BillProvider with ChangeNotifier {
  List<Bill> _bills = [];
  final StorageService _storageService = StorageService();
  PaymentProvider? _paymentProvider;

  List<Bill> get bills => _bills;

  void setPaymentProvider(PaymentProvider paymentProvider) {
    _paymentProvider = paymentProvider;
  }

  Future<void> loadBills() async {
    try {
      final data = await _storageService.readData('bills.json');
      _bills = data.map((json) {
        try {
          return Bill.fromJson(json);
        } catch (e) {
          print('Error loading bill: $e');
          return null;
        }
      }).where((bill) => bill != null).cast<Bill>().toList();

      print('Loaded ${_bills.length} bills successfully');
      notifyListeners();
    } catch (e) {
      print('Error loading bills: $e');
      _bills = [];
      notifyListeners();
    }
  }

  Future<void> generateBill(Bill bill) async {
    try {
      print('Generating bill for tenant: ${bill.tenantId}');

      // Validate bill data
      bool isValid = CalculationService.validateBillData(
        rentAmount: bill.rentAmount,
        electricityAmount: bill.electricityAmount,
        extraCharges: bill.extraCharges,
        arrearAmount: bill.arrearAmount,
      );

      if (!isValid) {
        throw Exception('Invalid bill data provided');
      }

      _bills.add(bill);
      await _saveBills();
      notifyListeners();
      print('Bill generated successfully with ID: ${bill.id}');
    } catch (e) {
      print('Error generating bill: $e');
      rethrow;
    }
  }

  // CRITICAL FIX: Get actual pending amount excluding bills already included elsewhere
  double getTotalPendingAmountForTenant(String tenantId, DateTime currentBillDate) {
    print('🔍 Calculating pending amount for tenant $tenantId before ${currentBillDate.toIso8601String()}');

    // CRITICAL: Only get bills that are actually pending and not handled elsewhere
    final effectivePendingBills = _bills
        .where((b) =>
    b.tenantId == tenantId &&
        b.generatedDate.isBefore(currentBillDate) &&
        !b.shouldExcludeFromTotals) // CRITICAL: Exclude bills already handled elsewhere
        .toList();

    double totalPending = 0.0;
    for (final bill in effectivePendingBills) {
      final outstandingAmount = bill.actualOutstandingAmount;
      if (outstandingAmount > 0) {
        totalPending += outstandingAmount;
        print('  📊 Bill ${bill.billMonth}: ₹${outstandingAmount.toStringAsFixed(0)} (status: ${bill.status})');
      }
    }

    print('  ✅ CORRECTED Total pending: ₹${totalPending.toStringAsFixed(0)} from ${effectivePendingBills.length} effective bills');

    // Debug: Show excluded bills
    final excludedBills = _bills
        .where((b) =>
    b.tenantId == tenantId &&
        b.generatedDate.isBefore(currentBillDate) &&
        b.shouldExcludeFromTotals)
        .toList();

    if (excludedBills.isNotEmpty) {
      print('  🚫 EXCLUDED ${excludedBills.length} bills from calculation:');
      for (final bill in excludedBills) {
        print('     - ${bill.billMonth}: ₹${bill.totalAmount.toStringAsFixed(0)} (${bill.status})');
      }
    }

    return totalPending;
  }

  // CRITICAL FIX: Mark bills whose arrears are included to prevent inflation
  Future<void> _markBillsAsArrearIncluded(List<String> billIds, String newBillId, DateTime inclusionDate) async {
    print('🏷️ Marking ${billIds.length} bills as arrear-included in bill $newBillId');

    for (final billId in billIds) {
      final billIndex = _bills.indexWhere((b) => b.id == billId);
      if (billIndex != -1) {
        final bill = _bills[billIndex];
        final outstandingAmount = bill.actualOutstandingAmount;

        // CRITICAL: Mark this bill as having its arrear included elsewhere
        _bills[billIndex] = bill.copyWithArrearInclusion(
          status: 'arrear_included',
          arrearIncludedInBillId: newBillId,
          arrearIncludedDate: inclusionDate,
          arrearIncludedAmount: outstandingAmount,
        );

        print('  ✅ Marked bill ${bill.billMonth} (${bill.id}) as arrear_included in ${newBillId}');
        print('     Amount included: ₹${outstandingAmount.toStringAsFixed(0)}');
      }
    }
  }

  // CRITICAL FIX: Enhanced bill generation with proper arrear tracking and prevention of inflation
  Future<Bill> generateBillWithArrears({
    required String tenantId,
    required String billMonth,
    required double rentAmount,
    required double electricityAmount,
    required List<ExtraCharge> extraCharges,
    required DateTime generatedDate,
    required DateTime dueDate,
    ElectricityReading? electricityReading,
    dynamic tenantProvider,
  }) async {
    try {
      print('🧾 Generating bill with arrears for tenant $tenantId ($billMonth)');

      // CRITICAL FIX: Get only actual pending amount (excluding already included bills)
      final totalPendingAmount = getTotalPendingAmountForTenant(tenantId, generatedDate);

      // CRITICAL FIX: Get IDs of bills that actually contribute to arrears (not already included)
      final arrearBillIds = _getEffectiveArrearBillIds(tenantId, generatedDate);

      // Calculate amounts
      final currentBillAmount = rentAmount + electricityAmount +
          extraCharges.fold(0.0, (sum, charge) => sum + charge.amount);
      final totalAmount = currentBillAmount + totalPendingAmount;

      print('  📊 Billing calculations:');
      print('     Current bill amount: ₹${currentBillAmount.toStringAsFixed(0)}');
      print('     CORRECTED Arrear amount: ₹${totalPendingAmount.toStringAsFixed(0)}');
      print('     Effective arrear bill IDs: ${arrearBillIds.join(', ')}');
      print('     CORRECTED Total amount: ₹${totalAmount.toStringAsFixed(0)}');

      // Create the bill
      final bill = Bill(
        id: '${DateTime.now().millisecondsSinceEpoch}_$tenantId',
        tenantId: tenantId,
        billMonth: billMonth,
        rentAmount: rentAmount,
        electricityAmount: electricityAmount,
        extraCharges: extraCharges,
        totalAmount: totalAmount,
        generatedDate: generatedDate,
        dueDate: dueDate,
        status: 'pending',
        electricityReading: electricityReading,
        arrearAmount: totalPendingAmount > 0 ? totalPendingAmount : null,
        currentBillAmount: currentBillAmount,
        arrearBillIds: arrearBillIds, // CRITICAL: Track which bills' arrears are included
      );

      await generateBill(bill);

      // CRITICAL FIX: Mark bills whose arrears are now included to prevent future double-counting
      if (arrearBillIds.isNotEmpty) {
        await _markBillsAsArrearIncluded(arrearBillIds, bill.id, generatedDate);
        await _saveBills(); // Save the status updates
        print('  🔒 Successfully marked ${arrearBillIds.length} bills as arrear_included to prevent inflation');
      }

      // Update tenant's electricity reading after bill generation
      if (electricityReading != null && tenantProvider != null) {
        await tenantProvider.updateTenantElectricityReading(
            tenantId,
            electricityReading.currentReading
        );
        print('  ⚡ Updated tenant electricity reading: ${electricityReading.currentReading} units');
      }

      return bill;
    } catch (e) {
      print('❌ Error generating bill with arrears: $e');
      rethrow;
    }
  }

  // CRITICAL FIX: Get IDs of bills that effectively contribute to arrears (not already included elsewhere)
  List<String> _getEffectiveArrearBillIds(String tenantId, DateTime currentBillDate) {
    final effectiveBills = _bills
        .where((b) =>
    b.tenantId == tenantId &&
        b.generatedDate.isBefore(currentBillDate) &&
        !b.shouldExcludeFromTotals && // CRITICAL: Exclude bills already handled elsewhere
        b.actualOutstandingAmount > 0) // Only bills with actual outstanding amounts
        .toList();

    final billIds = effectiveBills.map((b) => b.id).toList();

    print('  🎯 Effective arrear bill IDs: ${billIds.join(', ')}');
    print('  📊 Details:');
    for (final bill in effectiveBills) {
      print('     - ${bill.billMonth}: ₹${bill.actualOutstandingAmount.toStringAsFixed(0)} (${bill.status})');
    }

    return billIds;
  }

  // Enhanced payment processing with arrear settlement logic
  Future<void> recordPaymentForBill({
    required String billId,
    required double paymentAmount,
    DateTime? paymentDate,
    String paymentMethod = 'cash',
    String? notes,
  }) async {
    try {
      final billIndex = _bills.indexWhere((b) => b.id == billId);
      if (billIndex == -1) {
        throw Exception('Bill not found with ID: $billId');
      }

      final bill = _bills[billIndex];
      final actualPaymentDate = paymentDate ?? DateTime.now();

      // Record the payment first
      if (_paymentProvider != null) {
        await _paymentProvider!.recordPayment(
          billId: billId,
          tenantId: bill.tenantId,
          amount: paymentAmount,
          paymentDate: actualPaymentDate,
          paymentMethod: paymentMethod,
          notes: notes,
        );
      }

      // Get all payments for this bill to calculate totals
      final billPayments = _paymentProvider?.getPaymentsForBill(billId) ?? [];
      final totalPaidForBill = billPayments
          .where((p) => p.status == 'confirmed')
          .fold(0.0, (double sum, payment) => sum + payment.amount);

      // Calculate remaining amount
      final remainingAmount = bill.totalAmount - totalPaidForBill;

      // Determine bill status
      String billStatus;
      if (remainingAmount <= 0) {
        billStatus = 'paid';
      } else if (totalPaidForBill > 0) {
        billStatus = 'partial';
      } else {
        billStatus = bill.status; // Keep existing status
      }

      // FIXED: Handle arrear settlement when bill is fully paid
      if (billStatus == 'paid' && bill.includesArrears) {
        await _settlePreviousArrears(bill, actualPaymentDate);
      }

      // Update the bill with new payment information
      final updatedPaymentIds = List<String>.from(bill.paymentIds);
      if (_paymentProvider != null && billPayments.isNotEmpty) {
        final latestPayment = billPayments.last;
        if (!updatedPaymentIds.contains(latestPayment.id)) {
          updatedPaymentIds.add(latestPayment.id);
        }
      }

      // Update the current bill
      _bills[billIndex] = Bill(
        id: bill.id,
        tenantId: bill.tenantId,
        billMonth: bill.billMonth,
        rentAmount: bill.rentAmount,
        electricityAmount: bill.electricityAmount,
        extraCharges: bill.extraCharges,
        totalAmount: bill.totalAmount,
        generatedDate: bill.generatedDate,
        dueDate: bill.dueDate,
        status: billStatus,
        paymentDate: billStatus == 'paid' ? actualPaymentDate : bill.paymentDate,
        paidAmount: totalPaidForBill,
        remainingAmount: remainingAmount > 0 ? remainingAmount : null,
        electricityReading: bill.electricityReading,
        arrearAmount: bill.arrearAmount,
        arrearPaidDate: billStatus == 'paid' ? actualPaymentDate : bill.arrearPaidDate,
        paymentIds: updatedPaymentIds,
        currentBillAmount: bill.currentBillAmount,
        arrearBillIds: bill.arrearBillIds,
        arrearSettledByBillId: bill.arrearSettledByBillId,
        arrearSettledDate: bill.arrearSettledDate,
        arrearIncludedInBillId: bill.arrearIncludedInBillId,
        arrearIncludedDate: bill.arrearIncludedDate,
        arrearIncludedAmount: bill.arrearIncludedAmount,
      );

      await _saveBills();
      notifyListeners();

      print('💰 Payment recorded successfully. Bill status: $billStatus, Total paid: $totalPaidForBill, Remaining: $remainingAmount');
    } catch (e) {
      print('❌ Error recording payment: $e');
      rethrow;
    }
  }

  // Settle previous arrears when a bill with arrears is fully paid
  Future<void> _settlePreviousArrears(Bill currentBill, DateTime settlementDate) async {
    try {
      print('🔄 Settling previous arrears for bill: ${currentBill.id}');

      // Update all bills whose arrears are included in this bill
      for (final arrearBillId in currentBill.arrearBillIds) {
        final arrearBillIndex = _bills.indexWhere((b) => b.id == arrearBillId);
        if (arrearBillIndex != -1) {
          final arrearBill = _bills[arrearBillIndex];

          // Mark the arrear bill as settled by this bill
          _bills[arrearBillIndex] = arrearBill.copyWithArrearSettlement(
            status: 'arrear_settled',
            arrearSettledByBillId: currentBill.id,
            arrearSettledDate: settlementDate,
          );

          print('  ✅ Marked bill ${arrearBill.billMonth} (${arrearBill.id}) as arrear_settled, settled by ${currentBill.billMonth}');
        }
      }
    } catch (e) {
      print('❌ Error settling previous arrears: $e');
    }
  }

  // Get comprehensive billing history for a tenant
  List<Bill> getBillsForTenant(String tenantId) {
    return _bills
        .where((bill) => bill.tenantId == tenantId)
        .toList()
      ..sort((a, b) => b.generatedDate.compareTo(a.generatedDate));
  }

  // CRITICAL FIX: Enhanced bill summary with proper arrear handling - excluding double counted bills
  Map<String, dynamic> getBillSummaryForTenant(String tenantId) {
    final tenantBills = getBillsForTenant(tenantId);
    final totalBills = tenantBills.length;
    final paidBills = tenantBills.where((b) => b.status == 'paid').length;
    final pendingBills = tenantBills.where((b) => b.status == 'pending').length;
    final partialBills = tenantBills.where((b) => b.status == 'partial').length;
    final overdueBills = tenantBills.where((b) => b.isOverdue).length;
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').length;
    final arrearIncludedBills = tenantBills.where((b) => b.status == 'arrear_included').length;

    // CRITICAL FIX: Only count bills that actually contribute to financial totals
    final effectiveBills = tenantBills.where((b) => !b.shouldExcludeFromTotals).toList();
    final totalBilledAmount = effectiveBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
    final totalPaidAmount = tenantBills.fold(0.0, (double sum, bill) => sum + (bill.paidAmount ?? 0.0));

    // CRITICAL: Calculate outstanding excluding bills handled elsewhere
    final totalOutstanding = tenantBills
        .where((b) => !b.shouldExcludeFromTotals)
        .fold(0.0, (double sum, bill) => sum + bill.actualOutstandingAmount);

    final lastBill = tenantBills.isNotEmpty ? tenantBills.first : null;
    final nextDueDate = tenantBills
        .where((b) => !b.shouldExcludeFromTotals && b.actualOutstandingAmount > 0)
        .map((b) => b.dueDate)
        .fold<DateTime?>(null, (earliest, date) =>
    earliest == null || date.isBefore(earliest) ? date : earliest);

    return {
      'totalBills': totalBills,
      'paidBills': paidBills,
      'pendingBills': pendingBills,
      'partialBills': partialBills,
      'overdueBills': overdueBills,
      'arrearSettledBills': arrearSettledBills,
      'arrearIncludedBills': arrearIncludedBills, // CRITICAL: Track bills included as arrears elsewhere
      'effectiveBills': effectiveBills.length, // CRITICAL: Bills that actually count toward totals
      'effectiveBilledAmount': totalBilledAmount, // CRITICAL: Only effective bills - NO INFLATION
      'totalPaidAmount': totalPaidAmount,
      'totalOutstanding': totalOutstanding,
      'lastBillDate': lastBill?.generatedDate,
      'nextDueDate': nextDueDate,
      'paymentPercentage': totalBilledAmount > 0 ? (totalPaidAmount / totalBilledAmount) * 100 : 0,
      // DEBUG INFO
      'inflationPrevention': {
        'excludedBills': tenantBills.where((b) => b.shouldExcludeFromTotals).length,
        'excludedAmount': tenantBills.where((b) => b.shouldExcludeFromTotals).fold(0.0, (double sum, b) => sum + b.totalAmount),
      }
    };
  }

  // CRITICAL FIX: Get overdue bills excluding bills handled elsewhere
  List<Bill> getOverdueBills() {
    final now = DateTime.now();
    return _bills
        .where((bill) =>
    !bill.shouldExcludeFromTotals &&
        bill.actualOutstandingAmount > 0 &&
        bill.dueDate.isBefore(now))
        .toList();
  }

  // Get bills with partial payments
  List<Bill> getPartiallyPaidBills() {
    return _bills.where((bill) => bill.status == 'partial').toList();
  }

  // Get detailed bill information with enhanced arrear tracking
  Map<String, dynamic> getBillWithPayments(String billId) {
    final bill = _bills.firstWhere(
            (b) => b.id == billId,
        orElse: () => throw Exception('Bill not found')
    );
    final payments = _paymentProvider?.getPaymentsForBill(billId) ?? [];

    // Enhanced arrear information
    Map<String, dynamic> arrearInfo = {};
    if (bill.includesArrears) {
      final arrearBills = bill.arrearBillIds
          .map((id) => _bills.where((b) => b.id == id).firstOrNull)
          .where((b) => b != null)
          .cast<Bill>()
          .toList();

      arrearInfo = {
        'arrearBills': arrearBills.map((b) => {
          'id': b.id,
          'billMonth': b.billMonth,
          'amount': b.totalAmount,
          'status': b.status,
          'outstandingAmount': b.actualOutstandingAmount,
        }).toList(),
        'totalArrearAmount': bill.arrearAmount,
        'effectiveArrearAmount': arrearBills.fold(0.0, (double sum, b) => sum + b.actualOutstandingAmount),
      };
    }

    // Check if this bill was settled as arrear by another bill
    Map<String, dynamic> settlementInfo = {};
    if (bill.isArrearSettledElsewhere) {
      final settlingBill = _bills.where((b) => b.id == bill.arrearSettledByBillId).firstOrNull;
      if (settlingBill != null) {
        settlementInfo = {
          'settledBy': settlingBill.billMonth,
          'settledDate': bill.arrearSettledDate,
          'settlingBillId': bill.arrearSettledByBillId,
        };
      }
    }

    // CRITICAL NEW: Check if this bill's arrear was included in another bill
    Map<String, dynamic> inclusionInfo = {};
    if (bill.isArrearIncludedElsewhere) {
      final includingBill = _bills.where((b) => b.id == bill.arrearIncludedInBillId).firstOrNull;
      if (includingBill != null) {
        inclusionInfo = {
          'includedIn': includingBill.billMonth,
          'includedDate': bill.arrearIncludedDate,
          'includingBillId': bill.arrearIncludedInBillId,
          'includedAmount': bill.arrearIncludedAmount,
        };
      }
    }

    return {
      'bill': bill,
      'payments': payments,
      'totalPayments': payments.length,
      'totalPaid': payments.fold(0.0, (double sum, p) => sum + p.amount),
      'actualOutstanding': bill.actualOutstandingAmount,
      'shouldExcludeFromTotals': bill.shouldExcludeFromTotals,
      'paymentHistory': payments.map((p) => {
        'date': p.paymentDate,
        'amount': p.amount,
        'method': p.paymentMethod,
        'notes': p.notes,
      }).toList(),
      'arrearInfo': arrearInfo,
      'settlementInfo': settlementInfo,
      'inclusionInfo': inclusionInfo, // CRITICAL NEW: Information about arrear inclusion
    };
  }

  Future<void> _saveBills() async {
    try {
      final jsonData = _bills.map((bill) {
        try {
          return bill.toJson();
        } catch (e) {
          print('Error serializing bill: $e');
          return null;
        }
      }).where((json) => json != null).toList();

      await _storageService.writeData('bills.json', jsonData);
      print('💾 Bills saved successfully: ${jsonData.length} bills');
    } catch (e) {
      print('❌ Error saving bills: $e');
      rethrow;
    }
  }

  // CRITICAL FIX: Statistics and reporting methods with proper bill status handling
  double getTotalRevenue() {
    return _bills
        .where((bill) => bill.status == 'paid')
        .fold(0.0, (sum, bill) => sum + bill.totalAmount);
  }

  double getTotalPendingAmount() {
    return _bills
        .where((bill) => !bill.shouldExcludeFromTotals)
        .fold(0.0, (sum, bill) => sum + bill.actualOutstandingAmount);
  }

  int getOverdueBillsCount() {
    return getOverdueBills().length;
  }

  // CRITICAL FIX: Get monthly revenue report with proper tracking
  Map<String, double> getMonthlyRevenue() {
    final monthlyRevenue = <String, double>{};
    // Only count revenue from bills that were actually paid (not settled as arrears)
    for (final bill in _bills.where((b) => b.status == 'paid')) {
      final month = '${bill.generatedDate.year}-${bill.generatedDate.month.toString().padLeft(2, '0')}';
      monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + (bill.paidAmount ?? bill.totalAmount);
    }
    return monthlyRevenue;
  }

  // Get bills that were settled as arrears
  List<Bill> getArrearSettledBills() {
    return _bills.where((bill) => bill.status == 'arrear_settled').toList();
  }

  // CRITICAL NEW: Get bills that were included as arrears in other bills
  List<Bill> getArrearIncludedBills() {
    return _bills.where((bill) => bill.status == 'arrear_included').toList();
  }

  // CRITICAL FIX: Enhanced payment consolidation report with proper amount tracking
  Map<String, dynamic> getTenantPaymentConsolidation(String tenantId) {
    final tenantBills = getBillsForTenant(tenantId);
    final regularPaidBills = tenantBills.where((b) => b.status == 'paid').toList();
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').toList();
    final arrearIncludedBills = tenantBills.where((b) => b.status == 'arrear_included').toList();
    final effectiveBills = tenantBills.where((b) => !b.shouldExcludeFromTotals).toList();

    return {
      'totalBills': tenantBills.length,
      'effectiveBills': effectiveBills.length, // CRITICAL: Bills that actually contribute to totals
      'regularPaidBills': regularPaidBills.length,
      'arrearSettledBills': arrearSettledBills.length,
      'arrearIncludedBills': arrearIncludedBills.length, // CRITICAL NEW: Bills included as arrears
      'regularPaidAmount': regularPaidBills.fold(0.0, (double sum, b) => sum + (b.paidAmount ?? 0)),
      'arrearSettledAmount': arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
      'arrearIncludedAmount': arrearIncludedBills.fold(0.0, (double sum, b) => sum + (b.arrearIncludedAmount ?? b.totalAmount)),
      'effectiveBilledAmount': effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount), // CRITICAL: Only effective bills
      'settlementDetails': [
        ...arrearSettledBills.map((b) => {
          'type': 'settled',
          'billMonth': b.billMonth,
          'amount': b.totalAmount,
          'handledBy': b.arrearSettledByBillId,
          'handledDate': b.arrearSettledDate,
        }),
        ...arrearIncludedBills.map((b) => {
          'type': 'included',
          'billMonth': b.billMonth,
          'amount': b.arrearIncludedAmount ?? b.totalAmount,
          'handledBy': b.arrearIncludedInBillId,
          'handledDate': b.arrearIncludedDate,
        }),
      ],
    };
  }

  // CRITICAL FIX: Enhanced financial overview with proper bill categorization
  Map<String, dynamic> getFinancialOverview() {
    final allBills = _bills;
    final paidBills = allBills.where((b) => b.status == 'paid').toList();
    final arrearSettledBills = allBills.where((b) => b.status == 'arrear_settled').toList();
    final arrearIncludedBills = allBills.where((b) => b.status == 'arrear_included').toList();
    final effectiveBills = allBills.where((b) => !b.shouldExcludeFromTotals).toList();
    final pendingBills = allBills.where((b) => !b.shouldExcludeFromTotals && b.actualOutstandingAmount > 0).toList();

    return {
      'billCounts': {
        'total': allBills.length,
        'effective': effectiveBills.length, // CRITICAL: Bills that count toward totals
        'paid': paidBills.length,
        'pending': pendingBills.length,
        'arrearSettled': arrearSettledBills.length,
        'arrearIncluded': arrearIncludedBills.length, // CRITICAL NEW: Bills included as arrears
      },
      'amounts': {
        'totalGenerated': allBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
        'effectiveBilled': effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount), // CRITICAL: Only effective bills
        'totalRevenue': paidBills.fold(0.0, (double sum, b) => sum + (b.paidAmount ?? b.totalAmount)),
        'totalPending': pendingBills.fold(0.0, (double sum, b) => sum + b.actualOutstandingAmount),
        'arrearSettledAmount': arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
        'arrearIncludedAmount': arrearIncludedBills.fold(0.0, (double sum, b) => sum + (b.arrearIncludedAmount ?? b.totalAmount)),
      },
      'inflationPrevention': {
        'billsExcludedFromTotals': allBills.where((b) => b.shouldExcludeFromTotals).length,
        'amountPreventedFromDoubleCount': allBills.where((b) => b.shouldExcludeFromTotals).fold(0.0, (double sum, b) => sum + b.totalAmount),
      }
    };
  }

  // CRITICAL NEW: Get detailed bill status breakdown for debugging
  Map<String, dynamic> getBillStatusBreakdown(String tenantId) {
    final tenantBills = getBillsForTenant(tenantId);

    return {
      'tenantId': tenantId,
      'totalBills': tenantBills.length,
      'statusBreakdown': {
        'pending': tenantBills.where((b) => b.status == 'pending').length,
        'partial': tenantBills.where((b) => b.status == 'partial').length,
        'paid': tenantBills.where((b) => b.status == 'paid').length,
        'overdue': tenantBills.where((b) => b.status == 'overdue').length,
        'arrear_settled': tenantBills.where((b) => b.status == 'arrear_settled').length,
        'arrear_included': tenantBills.where((b) => b.status == 'arrear_included').length,
      },
      'effectiveVsTotal': {
        'effectiveBills': tenantBills.where((b) => !b.shouldExcludeFromTotals).length,
        'excludedBills': tenantBills.where((b) => b.shouldExcludeFromTotals).length,
        'effectiveAmount': tenantBills.where((b) => !b.shouldExcludeFromTotals).fold(0.0, (double sum, b) => sum + b.totalAmount),
        'excludedAmount': tenantBills.where((b) => b.shouldExcludeFromTotals).fold(0.0, (double sum, b) => sum + b.totalAmount),
      },
      'arrearTracking': {
        'billsWithArrears': tenantBills.where((b) => b.includesArrears).length,
        'billsSettledElsewhere': tenantBills.where((b) => b.isArrearSettledElsewhere).length,
        'billsIncludedElsewhere': tenantBills.where((b) => b.isArrearIncludedElsewhere).length,
      }
    };
  }
}