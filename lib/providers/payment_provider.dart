import 'package:flutter/material.dart';
import '../models/payment.dart';
import '../services/storage_service.dart';

class PaymentProvider with ChangeNotifier {
  List<Payment> _payments = [];
  final StorageService _storageService = StorageService();

  List<Payment> get payments => _payments;

  Future<void> loadPayments() async {
    try {
      final data = await _storageService.readData('payments.json');
      _payments = data.map((json) {
        try {
          return Payment.fromJson(json);
        } catch (e) {
          print('Error loading payment: $e');
          return null;
        }
      }).where((payment) => payment != null).cast<Payment>().toList();

      print('Loaded ${_payments.length} payments successfully');
      notifyListeners();
    } catch (e) {
      print('Error loading payments: $e');
      _payments = [];
      notifyListeners();
    }
  }

  Future<void> addPayment(Payment payment) async {
    try {
      _payments.add(payment);
      await _savePayments();
      notifyListeners();
      print('Payment added successfully: ${payment.id}');
    } catch (e) {
      print('Error adding payment: $e');
      rethrow;
    }
  }

  Future<void> updatePayment(Payment payment) async {
    try {
      final index = _payments.indexWhere((p) => p.id == payment.id);
      if (index != -1) {
        _payments[index] = payment;
        await _savePayments();
        notifyListeners();
        print('Payment updated successfully: ${payment.id}');
      }
    } catch (e) {
      print('Error updating payment: $e');
      rethrow;
    }
  }

  Future<void> deletePayment(String paymentId) async {
    try {
      _payments.removeWhere((payment) => payment.id == paymentId);
      await _savePayments();
      notifyListeners();
      print('Payment deleted successfully: $paymentId');
    } catch (e) {
      print('Error deleting payment: $e');
      rethrow;
    }
  }

  Future<void> _savePayments() async {
    try {
      final jsonData = _payments.map((payment) {
        try {
          return payment.toJson();
        } catch (e) {
          print('Error serializing payment: $e');
          return null;
        }
      }).where((json) => json != null).toList();

      await _storageService.writeData('payments.json', jsonData);
      print('Payments saved successfully: ${jsonData.length} payments');
    } catch (e) {
      print('Error saving payments: $e');
      rethrow;
    }
  }

  // Get payments for a specific tenant with sorting
  List<Payment> getPaymentsForTenant(String tenantId, {String sortBy = 'date', bool ascending = false}) {
    var filteredPayments = _payments.where((payment) => payment.tenantId == tenantId).toList();

    // Apply sorting
    switch (sortBy) {
      case 'date':
        filteredPayments.sort((a, b) => ascending
            ? a.paymentDate.compareTo(b.paymentDate)
            : b.paymentDate.compareTo(a.paymentDate));
        break;
      case 'amount':
        filteredPayments.sort((a, b) => ascending
            ? a.amount.compareTo(b.amount)
            : b.amount.compareTo(a.amount));
        break;
      case 'method':
        filteredPayments.sort((a, b) => ascending
            ? a.paymentMethod.compareTo(b.paymentMethod)
            : b.paymentMethod.compareTo(a.paymentMethod));
        break;
    }

    return filteredPayments;
  }

  // Get all payments with sorting options
  List<Payment> getAllPayments({String sortBy = 'date', bool ascending = false}) {
    var sortedPayments = List<Payment>.from(_payments);

    switch (sortBy) {
      case 'date':
        sortedPayments.sort((a, b) => ascending
            ? a.paymentDate.compareTo(b.paymentDate)
            : b.paymentDate.compareTo(a.paymentDate));
        break;
      case 'amount':
        sortedPayments.sort((a, b) => ascending
            ? a.amount.compareTo(b.amount)
            : b.amount.compareTo(a.amount));
        break;
      case 'tenant':
        sortedPayments.sort((a, b) => ascending
            ? a.tenantId.compareTo(b.tenantId)
            : b.tenantId.compareTo(a.tenantId));
        break;
      case 'method':
        sortedPayments.sort((a, b) => ascending
            ? a.paymentMethod.compareTo(b.paymentMethod)
            : b.paymentMethod.compareTo(a.paymentMethod));
        break;
    }

    return sortedPayments;
  }

  // Get payments for a specific bill
  List<Payment> getPaymentsForBill(String billId) {
    return _payments.where((payment) => payment.billId == billId).toList()
      ..sort((a, b) => a.paymentDate.compareTo(b.paymentDate));
  }

  // Get total amount paid by a tenant
  double getTotalPaidByTenant(String tenantId) {
    return _payments
        .where((payment) => payment.tenantId == tenantId && payment.status == 'confirmed')
        .fold(0.0, (sum, payment) => sum + payment.amount);
  }

  // Get total amount paid for a specific bill
  double getTotalPaidForBill(String billId) {
    return _payments
        .where((payment) => payment.billId == billId && payment.status == 'confirmed')
        .fold(0.0, (sum, payment) => sum + payment.amount);
  }

  // Get recent payments (last 30 days) with sorting
  List<Payment> getRecentPayments({String sortBy = 'date', bool ascending = false}) {
    final thirtyDaysAgo = DateTime.now().subtract(Duration(days: 30));
    var recentPayments = _payments
        .where((payment) => payment.paymentDate.isAfter(thirtyDaysAgo))
        .toList();

    // Apply sorting
    switch (sortBy) {
      case 'date':
        recentPayments.sort((a, b) => ascending
            ? a.paymentDate.compareTo(b.paymentDate)
            : b.paymentDate.compareTo(a.paymentDate));
        break;
      case 'amount':
        recentPayments.sort((a, b) => ascending
            ? a.amount.compareTo(b.amount)
            : b.amount.compareTo(a.amount));
        break;
    }

    return recentPayments;
  }

  // Get payments in date range with sorting
  List<Payment> getPaymentsInDateRange(DateTime startDate, DateTime endDate, {String sortBy = 'date', bool ascending = false}) {
    var dateRangePayments = _payments
        .where((payment) =>
    payment.paymentDate.isAfter(startDate.subtract(Duration(days: 1))) &&
        payment.paymentDate.isBefore(endDate.add(Duration(days: 1))))
        .toList();

    // Apply sorting
    switch (sortBy) {
      case 'date':
        dateRangePayments.sort((a, b) => ascending
            ? a.paymentDate.compareTo(b.paymentDate)
            : b.paymentDate.compareTo(a.paymentDate));
        break;
      case 'amount':
        dateRangePayments.sort((a, b) => ascending
            ? a.amount.compareTo(b.amount)
            : b.amount.compareTo(a.amount));
        break;
    }

    return dateRangePayments;
  }

  // FIXED: Enhanced payment recording with arrear settlement tracking
  Future<Payment> recordPayment({
    required String billId,
    required String tenantId,
    required double amount,
    DateTime? paymentDate,
    String paymentMethod = 'cash',
    String? notes,
    String? arrearSettlementType,
    List<String>? settledBillIds,
  }) async {
    try {
      final payment = Payment(
        id: '${DateTime.now().millisecondsSinceEpoch}_${tenantId}',
        billId: billId,
        tenantId: tenantId,
        amount: amount,
        paymentDate: paymentDate ?? DateTime.now(),
        paymentMethod: paymentMethod,
        notes: notes,
        status: 'confirmed',
        arrearSettlementType: arrearSettlementType,
        settledBillIds: settledBillIds ?? [],
      );

      await addPayment(payment);
      return payment;
    } catch (e) {
      print('Error recording payment: $e');
      rethrow;
    }
  }

  // Get payment summary for a tenant
  Map<String, dynamic> getTenantPaymentSummary(String tenantId) {
    final tenantPayments = getPaymentsForTenant(tenantId);
    final confirmedPayments = tenantPayments.where((p) => p.status == 'confirmed').toList();

    return {
      'totalPayments': tenantPayments.length,
      'confirmedPayments': confirmedPayments.length,
      'totalAmount': confirmedPayments.fold(0.0, (double sum, payment) => sum + payment.amount),
      'lastPaymentDate': confirmedPayments.isNotEmpty ? confirmedPayments.first.paymentDate : null,
      'paymentMethods': confirmedPayments.map((p) => p.paymentMethod).toSet().toList(),
      'arrearSettlements': confirmedPayments.where((p) => p.isArrearSettlement).length,
    };
  }

  // Get payment methods statistics
  Map<String, int> getPaymentMethodStats() {
    final methodCounts = <String, int>{};
    for (final payment in _payments.where((p) => p.status == 'confirmed')) {
      methodCounts[payment.paymentMethod] = (methodCounts[payment.paymentMethod] ?? 0) + 1;
    }
    return methodCounts;
  }

  // Get total revenue
  double getTotalRevenue() {
    return _payments
        .where((payment) => payment.status == 'confirmed')
        .fold(0.0, (sum, payment) => sum + payment.amount);
  }

  // Get monthly revenue breakdown
  Map<String, double> getMonthlyRevenue() {
    final monthlyRevenue = <String, double>{};
    for (final payment in _payments.where((p) => p.status == 'confirmed')) {
      final month = '${payment.paymentDate.year}-${payment.paymentDate.month.toString().padLeft(2, '0')}';
      monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + payment.amount;
    }
    return monthlyRevenue;
  }

  // ADDED: Get arrear settlement payments
  List<Payment> getArrearSettlementPayments() {
    return _payments.where((payment) => payment.isArrearSettlement).toList();
  }

  // ADDED: Get payments that settled multiple bills
  List<Payment> getMultiBillSettlementPayments() {
    return _payments.where((payment) => payment.settledMultipleBills).toList();
  }

  // ADDED: Get detailed payment analysis
  Map<String, dynamic> getPaymentAnalysis() {
    final confirmedPayments = _payments.where((p) => p.status == 'confirmed').toList();
    final arrearPayments = confirmedPayments.where((p) => p.isArrearSettlement).toList();

    return {
      'totalPayments': confirmedPayments.length,
      'totalAmount': confirmedPayments.fold(0.0, (double sum, p) => sum + p.amount),
      'regularPayments': confirmedPayments.length - arrearPayments.length,
      'arrearSettlementPayments': arrearPayments.length,
      'arrearSettlementAmount': arrearPayments.fold(0.0, (double sum, p) => sum + p.amount),
      'averagePaymentAmount': confirmedPayments.isNotEmpty
          ? confirmedPayments.fold(0.0, (double sum, p) => sum + p.amount) / confirmedPayments.length
          : 0.0,
    };
  }
}