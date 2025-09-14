import 'package:flutter/material.dart';
import '../models/bill.dart';
import '../services/storage_service.dart';
import '../services/calculation_service.dart';

class BillProvider with ChangeNotifier {
  List<Bill> _bills = [];
  final StorageService _storageService = StorageService();

  List<Bill> get bills => _bills;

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
      print('Bill data: ${bill.toJson()}');

      // Validate bill data using calculation service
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

  Future<void> updateBillStatus(
      String billId,
      String status, {
        DateTime? paymentDate,
        double? paidAmount,
        double? remainingAmount,
      }) async {
    try {
      final index = _bills.indexWhere((b) => b.id == billId);
      if (index != -1) {
        final bill = _bills[index];

        // Check if this payment covers arrear from previous bill
        if (paidAmount != null && bill.hasArrear && !bill.isArrearPaid) {
          await _updatePreviousBillArrearStatus(
              bill.tenantId,
              paymentDate ?? DateTime.now()
          );
        }

        _bills[index] = Bill(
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
          paidAmount: paidAmount ?? bill.paidAmount,
          remainingAmount: remainingAmount ?? bill.remainingAmount,
          electricityReading: bill.electricityReading,
          arrearAmount: bill.arrearAmount,
          arrearPaidDate: (paidAmount != null && bill.hasArrear)
              ? (paymentDate ?? DateTime.now())
              : bill.arrearPaidDate,
        );

        await _saveBills();
        notifyListeners();
        print('Bill status updated successfully');
      } else {
        print('Bill not found with ID: $billId');
      }
    } catch (e) {
      print('Error updating bill status: $e');
      rethrow;
    }
  }

  // IMPROVED: Update previous bill's arrear status when current bill is paid
  Future<void> _updatePreviousBillArrearStatus(String tenantId, DateTime paidDate) async {
    try {
      // Find ALL previous bills with remaining amount for this tenant
      final previousBills = _bills
          .where((b) =>
      b.tenantId == tenantId &&
          b.remainingAmount != null &&
          b.remainingAmount! > 0 &&
          b.arrearPaidDate == null)
          .toList();

      if (previousBills.isNotEmpty) {
        // Sort by date and update all unpaid bills
        previousBills.sort((a, b) => a.generatedDate.compareTo(b.generatedDate));

        for (final previousBill in previousBills) {
          final index = _bills.indexWhere((b) => b.id == previousBill.id);
          if (index != -1) {
            _bills[index] = Bill(
              id: previousBill.id,
              tenantId: previousBill.tenantId,
              billMonth: previousBill.billMonth,
              rentAmount: previousBill.rentAmount,
              electricityAmount: previousBill.electricityAmount,
              extraCharges: previousBill.extraCharges,
              totalAmount: previousBill.totalAmount,
              generatedDate: previousBill.generatedDate,
              dueDate: previousBill.dueDate,
              status: 'paid', // Mark as paid since arrear is now paid
              paymentDate: previousBill.paymentDate,
              paidAmount: previousBill.totalAmount, // Set full amount as paid
              remainingAmount: 0.0, // Clear remaining amount
              electricityReading: previousBill.electricityReading,
              arrearAmount: previousBill.arrearAmount,
              arrearPaidDate: paidDate, // Mark when arrear was paid
            );
          }
        }
      }
    } catch (e) {
      print('Error updating previous bill arrear status: $e');
    }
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

  List<Bill> getBillsForTenant(String tenantId) {
    try {
      return _bills.where((bill) => bill.tenantId == tenantId).toList();
    } catch (e) {
      print('Error getting bills for tenant: $e');
      return [];
    }
  }

  List<Bill> getOverdueBills() {
    try {
      final now = DateTime.now();
      return _bills
          .where((bill) =>
      bill.status != 'paid' &&
          bill.dueDate.isBefore(now) &&
          // IMPROVED: Don't show bills where arrear is already paid
          !(bill.hasArrear && bill.isArrearPaid && bill.status == 'partial'))
          .toList();
    } catch (e) {
      print('Error getting overdue bills: $e');
      return [];
    }
  }

  // IMPROVED: Get ALL pending amounts for a tenant (not just one previous bill)
  double getTotalPendingAmountForTenant(String tenantId, DateTime currentBillDate) {
    try {
      final pendingBills = _bills
          .where((b) =>
      b.tenantId == tenantId &&
          b.generatedDate.isBefore(currentBillDate) &&
          (b.status == 'pending' ||
              (b.status == 'partial' && b.remainingAmount != null && b.remainingAmount! > 0)))
          .toList();

      double totalPending = 0.0;
      for (final bill in pendingBills) {
        if (bill.status == 'pending') {
          totalPending += bill.totalAmount;
        } else if (bill.status == 'partial' && bill.remainingAmount != null) {
          totalPending += bill.remainingAmount!;
        }
      }

      print('Total pending amount for tenant $tenantId: ₹$totalPending');
      return totalPending;
    } catch (e) {
      print('Error calculating total pending amount for tenant: $e');
      return 0.0;
    }
  }

  // Get previous bill with unpaid amount for arrear calculation (keep for backward compatibility)
  Bill? getPreviousBillWithArrear(String tenantId, DateTime currentBillDate) {
    try {
      final previousBills = _bills
          .where((b) =>
      b.tenantId == tenantId &&
          b.generatedDate.isBefore(currentBillDate) &&
          b.remainingAmount != null &&
          b.remainingAmount! > 0)
          .toList();

      if (previousBills.isNotEmpty) {
        previousBills.sort((a, b) => b.generatedDate.compareTo(a.generatedDate));
        return previousBills.first;
      }
      return null;
    } catch (e) {
      print('Error getting previous bill with arrear: $e');
      return null;
    }
  }

  // Delegate calculation methods to CalculationService
  double getTotalExtraCharges(List<ExtraCharge> charges) {
    return CalculationService.getTotalExtraCharges(charges);
  }

  double calculateBillTotal({
    required double rentAmount,
    required double electricityAmount,
    required List<ExtraCharge> extraCharges,
    double pendingAmount = 0.0,
  }) {
    return CalculationService.calculateBillTotal(
      rentAmount: rentAmount,
      electricityAmount: electricityAmount,
      extraCharges: extraCharges,
      pendingAmount: pendingAmount,
    );
  }

  // Debug method to check bill data - delegate to service
  void debugBillData(Bill bill) {
    CalculationService.debugBillData(bill);
  }

  // IMPROVED: Statistics methods using CalculationService
  double getTotalRevenue() {
    return CalculationService.calculateTotalRevenue(_bills);
  }

  double getTotalPendingAmount() {
    // Only count bills that are truly pending (not where arrear is already paid)
    final pendingBills = _bills.where((bill) =>
    (bill.status == 'pending') ||
        (bill.status == 'partial' && bill.remainingAmount != null && bill.remainingAmount! > 0 && !bill.isArrearPaid)
    ).toList();

    return pendingBills.fold(0.0, (sum, bill) {
      if (bill.status == 'pending') {
        return sum + bill.totalAmount;
      } else if (bill.status == 'partial' && bill.remainingAmount != null) {
        return sum + bill.remainingAmount!;
      }
      return sum;
    });
  }

  int getOverdueBillsCount() {
    return getOverdueBills().length;
  }
}
