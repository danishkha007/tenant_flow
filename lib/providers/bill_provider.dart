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

  // FIXED: Enhanced payment processing with arrear settlement logic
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
      );

      await _saveBills();
      notifyListeners();

      print('Payment recorded successfully. Bill status: $billStatus, Total paid: $totalPaidForBill, Remaining: $remainingAmount');
    } catch (e) {
      print('Error recording payment: $e');
      rethrow;
    }
  }

  // FIXED: Settle previous arrears when a bill with arrears is fully paid
  Future<void> _settlePreviousArrears(Bill currentBill, DateTime settlementDate) async {
    try {
      print('Settling previous arrears for bill: ${currentBill.id}');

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

          print('✅ Marked bill ${arrearBill.billMonth} (${arrearBill.id}) as arrear_settled, settled by ${currentBill.billMonth}');
        }
      }
    } catch (e) {
      print('Error settling previous arrears: $e');
    }
  }

  // FIXED: Enhanced pending amount calculation to exclude bills settled elsewhere
  double getTotalPendingAmountForTenant(String tenantId, DateTime currentBillDate) {
    final pendingBills = _bills
        .where((b) =>
    b.tenantId == tenantId &&
        b.generatedDate.isBefore(currentBillDate) &&
        b.status != 'paid' &&
        b.status != 'arrear_settled') // FIXED: Exclude bills settled elsewhere
        .toList();

    double totalPending = 0.0;
    for (final bill in pendingBills) {
      if (bill.status == 'pending') {
        totalPending += bill.totalAmount;
      } else if (bill.status == 'partial' && bill.remainingAmount != null) {
        totalPending += bill.remainingAmount!;
      }
    }

    print('Total pending amount for tenant $tenantId: ₹${totalPending.toStringAsFixed(0)}');
    return totalPending;
  }

  // FIXED: Enhanced bill generation with proper arrear tracking
  Future<Bill> generateBillWithArrears({
    required String tenantId,
    required String billMonth,
    required double rentAmount,
    required double electricityAmount,
    required List<ExtraCharge> extraCharges,
    required DateTime generatedDate,
    required DateTime dueDate,
    ElectricityReading? electricityReading,
  }) async {
    try {
      // Get pending amount from previous bills (excluding already settled)
      final totalPendingAmount = getTotalPendingAmountForTenant(tenantId, generatedDate);

      // Get the IDs of bills that contribute to arrears
      final arrearBillIds = _getArrearBillIds(tenantId, generatedDate);

      // Calculate amounts
      final currentBillAmount = rentAmount + electricityAmount +
          extraCharges.fold(0.0, (sum, charge) => sum + charge.amount);
      final totalAmount = currentBillAmount + totalPendingAmount;

      print('Generating bill for tenant $tenantId:');
      print('  Current bill amount: ₹${currentBillAmount.toStringAsFixed(0)}');
      print('  Arrear amount: ₹${totalPendingAmount.toStringAsFixed(0)}');
      print('  Arrear bill IDs: ${arrearBillIds.join(', ')}');
      print('  Total amount: ₹${totalAmount.toStringAsFixed(0)}');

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
        arrearBillIds: arrearBillIds, // FIXED: Track which bills' arrears are included
      );

      await generateBill(bill);
      return bill;
    } catch (e) {
      print('Error generating bill with arrears: $e');
      rethrow;
    }
  }

  // FIXED: Get IDs of bills that contribute to arrears
  List<String> _getArrearBillIds(String tenantId, DateTime currentBillDate) {
    return _bills
        .where((b) =>
    b.tenantId == tenantId &&
        b.generatedDate.isBefore(currentBillDate) &&
        b.status != 'paid' &&
        b.status != 'arrear_settled')
        .map((b) => b.id)
        .toList();
  }

  // Get comprehensive billing history for a tenant
  List<Bill> getBillsForTenant(String tenantId) {
    return _bills
        .where((bill) => bill.tenantId == tenantId)
        .toList()
      ..sort((a, b) => b.generatedDate.compareTo(a.generatedDate));
  }

  // FIXED: Enhanced bill summary with proper arrear handling - excluding arrear_settled from totals
  Map<String, dynamic> getBillSummaryForTenant(String tenantId) {
    final tenantBills = getBillsForTenant(tenantId);
    final totalBills = tenantBills.length;
    final paidBills = tenantBills.where((b) => b.status == 'paid').length;
    final pendingBills = tenantBills.where((b) => b.status == 'pending').length;
    final partialBills = tenantBills.where((b) => b.status == 'partial').length;
    final overdueBills = tenantBills.where((b) => b.isOverdue).length;
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').length;

    // CRITICAL FIX: Exclude arrear_settled bills from financial totals
    final effectiveBills = tenantBills.where((b) => b.status != 'arrear_settled').toList();
    final totalBilledAmount = effectiveBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
    final totalPaidAmount = tenantBills.fold(0.0, (double sum, bill) => sum + (bill.paidAmount ?? 0.0));

    // FIXED: Calculate outstanding excluding bills settled elsewhere
    final totalOutstanding = tenantBills
        .where((b) => b.status != 'paid' && b.status != 'arrear_settled')
        .fold(0.0, (double sum, bill) => sum + (bill.remainingAmount ?? bill.totalAmount));

    final lastBill = tenantBills.isNotEmpty ? tenantBills.first : null;
    final nextDueDate = tenantBills
        .where((b) => b.status != 'paid' && b.status != 'arrear_settled')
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
      'effectiveBilledAmount': totalBilledAmount, // FIXED: Only effective bills
      'totalPaidAmount': totalPaidAmount,
      'totalOutstanding': totalOutstanding,
      'lastBillDate': lastBill?.generatedDate,
      'nextDueDate': nextDueDate,
      'paymentPercentage': totalBilledAmount > 0 ? (totalPaidAmount / totalBilledAmount) * 100 : 0,
    };
  }

  // Get overdue bills excluding settled arrears
  List<Bill> getOverdueBills() {
    final now = DateTime.now();
    return _bills
        .where((bill) =>
    bill.status != 'paid' &&
        bill.status != 'arrear_settled' &&
        bill.dueDate.isBefore(now))
        .toList();
  }

  // Get bills with partial payments
  List<Bill> getPartiallyPaidBills() {
    return _bills.where((bill) => bill.status == 'partial').toList();
  }

  // Get detailed bill information with payments and arrear info
  Map<String, dynamic> getBillWithPayments(String billId) {
    final bill = _bills.firstWhere(
            (b) => b.id == billId,
        orElse: () => throw Exception('Bill not found')
    );
    final payments = _paymentProvider?.getPaymentsForBill(billId) ?? [];

    // FIXED: Include arrear settlement information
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
        }).toList(),
        'totalArrearAmount': bill.arrearAmount,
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

    return {
      'bill': bill,
      'payments': payments,
      'totalPayments': payments.length,
      'totalPaid': payments.fold(0.0, (double sum, p) => sum + p.amount),
      'paymentHistory': payments.map((p) => {
        'date': p.paymentDate,
        'amount': p.amount,
        'method': p.paymentMethod,
        'notes': p.notes,
      }).toList(),
      'arrearInfo': arrearInfo,
      'settlementInfo': settlementInfo,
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
      print('Bills saved successfully: ${jsonData.length} bills');
    } catch (e) {
      print('Error saving bills: $e');
      rethrow;
    }
  }

  // FIXED: Statistics and reporting methods excluding arrear_settled bills
  double getTotalRevenue() {
    return _bills
        .where((bill) => bill.status == 'paid')
        .fold(0.0, (sum, bill) => sum + bill.totalAmount);
  }

  double getTotalPendingAmount() {
    return _bills
        .where((bill) => bill.status != 'paid' && bill.status != 'arrear_settled')
        .fold(0.0, (sum, bill) => sum + (bill.remainingAmount ?? bill.totalAmount));
  }

  int getOverdueBillsCount() {
    return getOverdueBills().length;
  }

  // FIXED: Get monthly revenue report excluding double counting
  Map<String, double> getMonthlyRevenue() {
    final monthlyRevenue = <String, double>{};
    // Only count revenue from bills that were actually paid (not settled as arrears)
    for (final bill in _bills.where((b) => b.status == 'paid')) {
      final month = '${bill.generatedDate.year}-${bill.generatedDate.month.toString().padLeft(2, '0')}';
      monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + (bill.paidAmount ?? bill.totalAmount);
    }
    return monthlyRevenue;
  }

  // ADDED: Get bills that were settled as arrears
  List<Bill> getArrearSettledBills() {
    return _bills.where((bill) => bill.status == 'arrear_settled').toList();
  }

  // FIXED: Get payment consolidation report for a tenant with corrected amounts
  Map<String, dynamic> getTenantPaymentConsolidation(String tenantId) {
    final tenantBills = getBillsForTenant(tenantId);
    final regularPaidBills = tenantBills.where((b) => b.status == 'paid').toList();
    final arrearSettledBills = tenantBills.where((b) => b.status == 'arrear_settled').toList();
    final effectiveBills = tenantBills.where((b) => b.status != 'arrear_settled').toList();

    return {
      'totalBills': tenantBills.length,
      'effectiveBills': effectiveBills.length, // Bills that actually contribute to totals
      'regularPaidBills': regularPaidBills.length,
      'arrearSettledBills': arrearSettledBills.length,
      'regularPaidAmount': regularPaidBills.fold(0.0, (double sum, b) => sum + (b.paidAmount ?? 0)),
      'arrearSettledAmount': arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
      'effectiveBilledAmount': effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
      'settlementDetails': arrearSettledBills.map((b) => {
        'billMonth': b.billMonth,
        'amount': b.totalAmount,
        'settledBy': b.arrearSettledByBillId,
        'settledDate': b.arrearSettledDate,
      }).toList(),
    };
  }

  // ADDED: Get comprehensive financial overview
  Map<String, dynamic> getFinancialOverview() {
    final allBills = _bills;
    final paidBills = allBills.where((b) => b.status == 'paid').toList();
    final arrearSettledBills = allBills.where((b) => b.status == 'arrear_settled').toList();
    final effectiveBills = allBills.where((b) => b.status != 'arrear_settled').toList();
    final pendingBills = allBills.where((b) => b.status == 'pending' || b.status == 'partial').toList();

    return {
      'billCounts': {
        'total': allBills.length,
        'effective': effectiveBills.length,
        'paid': paidBills.length,
        'pending': pendingBills.length,
        'arrearSettled': arrearSettledBills.length,
      },
      'amounts': {
        'totalGenerated': allBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
        'effectiveBilled': effectiveBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
        'totalRevenue': paidBills.fold(0.0, (double sum, b) => sum + (b.paidAmount ?? b.totalAmount)),
        'totalPending': pendingBills.fold(0.0, (double sum, b) => sum + (b.remainingAmount ?? b.totalAmount)),
        'arrearSettledAmount': arrearSettledBills.fold(0.0, (double sum, b) => sum + b.totalAmount),
      },
    };
  }
}