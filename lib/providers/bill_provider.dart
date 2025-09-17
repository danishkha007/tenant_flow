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

  // FIXED: Enhanced payment processing with updated bill status logic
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

      // FIXED: Determine bill status with proper logic
      String billStatus;
      if (remainingAmount <= 0) {
        billStatus = 'paid';
      } else if (totalPaidForBill > 0) {
        billStatus = 'partial';
      } else {
        billStatus = bill.status; // Keep existing status
      }

      // Update the bill with new payment information
      final updatedPaymentIds = List<String>.from(bill.paymentIds);
      if (_paymentProvider != null && billPayments.isNotEmpty) {
        final latestPayment = billPayments.last;
        if (!updatedPaymentIds.contains(latestPayment.id)) {
          updatedPaymentIds.add(latestPayment.id);
        }
      }

      // FIXED: Create updated bill with consolidated payment tracking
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
      );

      await _saveBills();
      notifyListeners();

      print('Payment recorded successfully. Bill status: $billStatus, Total paid: $totalPaidForBill, Remaining: $remainingAmount');
    } catch (e) {
      print('Error recording payment: $e');
      rethrow;
    }
  }

  // FIXED: Updated method name to avoid confusion
  Future<void> updateBillPaymentStatus({
    required String billId,
    required String status,
    DateTime? paymentDate,
    double? paymentAmount,
    double? remainingAmount,
  }) async {
    try {
      final billIndex = _bills.indexWhere((b) => b.id == billId);
      if (billIndex == -1) {
        throw Exception('Bill not found with ID: $billId');
      }

      final bill = _bills[billIndex];

      // Get all payments for this bill to ensure consistency
      final billPayments = _paymentProvider?.getPaymentsForBill(billId) ?? [];
      final totalPaidForBill = billPayments
          .where((p) => p.status == 'confirmed')
          .fold(0.0, (double sum, payment) => sum + payment.amount);

      // Calculate actual remaining amount
      final actualRemainingAmount = bill.totalAmount - totalPaidForBill;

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
        status: status,
        paymentDate: paymentDate ?? bill.paymentDate,
        paidAmount: totalPaidForBill,
        remainingAmount: actualRemainingAmount > 0 ? actualRemainingAmount : null,
        electricityReading: bill.electricityReading,
        arrearAmount: bill.arrearAmount,
        arrearPaidDate: status == 'paid' ? (paymentDate ?? DateTime.now()) : bill.arrearPaidDate,
        paymentIds: bill.paymentIds,
        currentBillAmount: bill.currentBillAmount,
      );

      await _saveBills();
      notifyListeners();
      print('Bill status updated: $status');
    } catch (e) {
      print('Error updating bill status: $e');
      rethrow;
    }
  }

  // Get comprehensive billing history for a tenant
  List<Bill> getBillsForTenant(String tenantId) {
    return _bills
        .where((bill) => bill.tenantId == tenantId)
        .toList()
      ..sort((a, b) => b.generatedDate.compareTo(a.generatedDate));
  }

  // Get bill summary for tenant
  Map<String, dynamic> getBillSummaryForTenant(String tenantId) {
    final tenantBills = getBillsForTenant(tenantId);
    final totalBills = tenantBills.length;
    final paidBills = tenantBills.where((b) => b.status == 'paid').length;
    final pendingBills = tenantBills.where((b) => b.status == 'pending').length;
    final partialBills = tenantBills.where((b) => b.status == 'partial').length;
    final overdueBills = tenantBills.where((b) => b.isOverdue).length;

    final totalBilledAmount = tenantBills.fold(0.0, (double sum, bill) => sum + bill.totalAmount);
    final totalPaidAmount = tenantBills.fold(0.0, (double sum, bill) => sum + (bill.paidAmount ?? 0.0));
    final totalOutstanding = tenantBills
        .where((b) => b.status != 'paid')
        .fold(0.0, (double sum, bill) => sum + (bill.remainingAmount ?? bill.totalAmount));

    final lastBill = tenantBills.isNotEmpty ? tenantBills.first : null;
    final nextDueDate = tenantBills
        .where((b) => b.status != 'paid')
        .map((b) => b.dueDate)
        .fold<DateTime?>(null, (earliest, date) =>
    earliest == null || date.isBefore(earliest) ? date : earliest);

    return {
      'totalBills': totalBills,
      'paidBills': paidBills,
      'pendingBills': pendingBills,
      'partialBills': partialBills,
      'overdueBills': overdueBills,
      'totalBilledAmount': totalBilledAmount,
      'totalPaidAmount': totalPaidAmount,
      'totalOutstanding': totalOutstanding,
      'lastBillDate': lastBill?.generatedDate,
      'nextDueDate': nextDueDate,
      'paymentPercentage': totalBilledAmount > 0 ? (totalPaidAmount / totalBilledAmount) * 100 : 0,
    };
  }

  // Get overdue bills with enhanced logic
  List<Bill> getOverdueBills() {
    final now = DateTime.now();
    return _bills
        .where((bill) =>
    bill.status != 'paid' &&
        bill.dueDate.isBefore(now))
        .toList();
  }

  // Get bills with partial payments
  List<Bill> getPartiallyPaidBills() {
    return _bills.where((bill) => bill.status == 'partial').toList();
  }

  // Calculate total pending amount for tenant (for new bill generation)
  double getTotalPendingAmountForTenant(String tenantId, DateTime currentBillDate) {
    final pendingBills = _bills
        .where((b) =>
    b.tenantId == tenantId &&
        b.generatedDate.isBefore(currentBillDate) &&
        b.status != 'paid')
        .toList();

    double totalPending = 0.0;
    for (final bill in pendingBills) {
      if (bill.status == 'pending') {
        totalPending += bill.totalAmount;
      } else if (bill.status == 'partial' && bill.remainingAmount != null) {
        totalPending += bill.remainingAmount!;
      }
    }
    return totalPending;
  }

  // Get detailed bill information with payments
  Map<String, dynamic> getBillWithPayments(String billId) {
    final bill = _bills.firstWhere(
            (b) => b.id == billId,
        orElse: () => throw Exception('Bill not found')
    );
    final payments = _paymentProvider?.getPaymentsForBill(billId) ?? [];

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

  // Statistics and reporting methods
  double getTotalRevenue() {
    return _bills
        .where((bill) => bill.status == 'paid')
        .fold(0.0, (sum, bill) => sum + bill.totalAmount);
  }

  double getTotalPendingAmount() {
    return _bills
        .where((bill) => bill.status != 'paid')
        .fold(0.0, (sum, bill) => sum + (bill.remainingAmount ?? bill.totalAmount));
  }

  int getOverdueBillsCount() {
    return getOverdueBills().length;
  }

  // Get monthly revenue report
  Map<String, double> getMonthlyRevenue() {
    final monthlyRevenue = <String, double>{};
    for (final bill in _bills.where((b) => b.status == 'paid')) {
      final month = '${bill.generatedDate.year}-${bill.generatedDate.month.toString().padLeft(2, '0')}';
      monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + (bill.paidAmount ?? bill.totalAmount);
    }
    return monthlyRevenue;
  }
}