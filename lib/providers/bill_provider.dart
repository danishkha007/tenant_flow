import 'package:flutter/material.dart';
import '../models/bill.dart';
import '../services/storage_service.dart';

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

      _bills.add(bill);
      await _saveBills();
      notifyListeners();

      print('Bill generated successfully with ID: ${bill.id}');
    } catch (e) {
      print('Error generating bill: $e');
      rethrow;
    }
  }

  Future<void> updateBillStatus(String billId, String status, {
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
          await _updatePreviousBillArrearStatus(bill.tenantId, paymentDate ?? DateTime.now());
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

  // Update previous bill's arrear status when current bill is paid
  Future<void> _updatePreviousBillArrearStatus(String tenantId, DateTime paidDate) async {
    try {
      // Find the previous bill with remaining amount for this tenant
      final previousBills = _bills
          .where((b) => b.tenantId == tenantId &&
          b.remainingAmount != null &&
          b.remainingAmount! > 0 &&
          b.arrearPaidDate == null)
          .toList();

      if (previousBills.isNotEmpty) {
        // Sort by date and get the most recent unpaid bill
        previousBills.sort((a, b) => b.generatedDate.compareTo(a.generatedDate));
        final previousBill = previousBills.first;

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
            status: previousBill.status,
            paymentDate: previousBill.paymentDate,
            paidAmount: previousBill.paidAmount,
            remainingAmount: 0.0, // Clear remaining amount
            electricityReading: previousBill.electricityReading,
            arrearAmount: previousBill.arrearAmount,
            arrearPaidDate: paidDate, // Mark when arrear was paid
          );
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
      return _bills.where((bill) =>
      bill.status != 'paid' && bill.dueDate.isBefore(now)).toList();
    } catch (e) {
      print('Error getting overdue bills: $e');
      return [];
    }
  }

  // Get previous bill with unpaid amount for arrear calculation
  Bill? getPreviousBillWithArrear(String tenantId, DateTime currentBillDate) {
    try {
      final previousBills = _bills
          .where((b) => b.tenantId == tenantId &&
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

  double getTotalExtraCharges(List<ExtraCharge> charges) {
    try {
      if (charges.isEmpty) return 0.0;
      return charges.fold(0.0, (sum, charge) => sum + (charge.amount ?? 0.0));
    } catch (e) {
      print('Error calculating total extra charges: $e');
      return 0.0;
    }
  }

  // Helper method to safely calculate bill totals
  double calculateBillTotal({
    required double rentAmount,
    required double electricityAmount,
    required List<ExtraCharge> extraCharges,
    double pendingAmount = 0.0,
  }) {
    try {
      final extraTotal = getTotalExtraCharges(extraCharges);
      final total = rentAmount + electricityAmount + extraTotal + pendingAmount;
      print('Bill total calculation: rent=$rentAmount, electricity=$electricityAmount, extra=$extraTotal, pending=$pendingAmount, total=$total');
      return total;
    } catch (e) {
      print('Error calculating bill total: $e');
      return rentAmount; // Return at least the rent amount
    }
  }

  // Debug method to check bill data
  void debugBillData(Bill bill) {
    try {
      print('=== BILL DEBUG ===');
      print('ID: ${bill.id}');
      print('Tenant ID: ${bill.tenantId}');
      print('Month: ${bill.billMonth}');
      print('Rent: ₹${bill.rentAmount}');
      print('Electricity: ₹${bill.electricityAmount}');
      print('Extra Charges: ${bill.extraCharges.length} items');
      for (int i = 0; i < bill.extraCharges.length; i++) {
        final charge = bill.extraCharges[i];
        print('  - ${charge.label}: ₹${charge.amount}');
      }
      if (bill.hasArrear) {
        print('Arrear: ₹${bill.arrearAmount}');
        print('Arrear Paid: ${bill.isArrearPaid ? 'Yes (${bill.arrearPaidDate})' : 'No'}');
      }
      print('Total: ₹${bill.totalAmount}');
      print('Status: ${bill.status}');
      if (bill.electricityReading != null) {
        print('Electricity Reading: ${bill.electricityReading.toString()}');
      }
      print('================');
    } catch (e) {
      print('Error in debug: $e');
    }
  }
}