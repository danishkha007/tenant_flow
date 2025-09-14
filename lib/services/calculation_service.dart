import '../models/bill.dart';
import '../models/tenant.dart';

class CalculationService {
  // Calculate total extra charges safely
  static double getTotalExtraCharges(List<ExtraCharge> charges) {
    try {
      if (charges.isEmpty) return 0.0;
      return charges.fold(0.0, (sum, charge) => sum + charge.amount);
    } catch (e) {
      print('Error calculating total extra charges: $e');
      return 0.0;
    }
  }

  // Helper method to safely calculate bill totals
  static double calculateBillTotal({
    required double rentAmount,
    required double electricityAmount,
    required List<ExtraCharge> extraCharges,
    double pendingAmount = 0.0,
    double arrearAmount = 0.0,
  }) {
    try {
      final extraTotal = getTotalExtraCharges(extraCharges);
      final total = rentAmount + electricityAmount + extraTotal + pendingAmount + arrearAmount;
      print('Bill total calculation: rent=$rentAmount, electricity=$electricityAmount, extra=$extraTotal, pending=$pendingAmount, arrear=$arrearAmount, total=$total');
      return total;
    } catch (e) {
      print('Error calculating bill total: $e');
      return rentAmount; // Return at least the rent amount
    }
  }

  // Calculate electricity units consumed
  static double calculateUnitsConsumed(double previousReading, double currentReading) {
    try {
      if (currentReading < previousReading) return 0.0;
      return currentReading - previousReading;
    } catch (e) {
      print('Error calculating units consumed: $e');
      return 0.0;
    }
  }

  // Calculate electricity amount
  static double calculateElectricityAmount(double unitsConsumed, double ratePerUnit) {
    try {
      return unitsConsumed * ratePerUnit;
    } catch (e) {
      print('Error calculating electricity amount: $e');
      return 0.0;
    }
  }

  // Calculate current rent with yearly increases
  static double calculateCurrentRent(double baseRent, DateTime moveInDate, {double yearlyIncreaseRate = 0.10}) {
    try {
      final yearsLived = DateTime.now().difference(moveInDate).inDays / 365;
      final increases = (yearsLived.floor() > 0) ? yearsLived.floor() : 0;
      return baseRent * (1 + (yearlyIncreaseRate * increases));
    } catch (e) {
      print('Error calculating current rent: $e');
      return baseRent;
    }
  }

  // Calculate total revenue from paid bills
  static double calculateTotalRevenue(List<Bill> bills) {
    try {
      return bills
          .where((bill) => bill.status == 'paid')
          .fold(0.0, (sum, bill) => sum + bill.totalAmount);
    } catch (e) {
      print('Error calculating total revenue: $e');
      return 0.0;
    }
  }

  // Calculate total pending amount
  static double calculateTotalPendingAmount(List<Bill> bills) {
    try {
      return bills
          .where((bill) => bill.status == 'pending' || bill.status == 'overdue')
          .fold(0.0, (sum, bill) => sum + bill.totalAmount);
    } catch (e) {
      print('Error calculating total pending amount: $e');
      return 0.0;
    }
  }

  // Get overdue bills count
  static int getOverdueBillsCount(List<Bill> bills) {
    try {
      final now = DateTime.now();
      return bills.where((bill) =>
      bill.status != 'paid' && bill.dueDate.isBefore(now)).length;
    } catch (e) {
      print('Error getting overdue bills count: $e');
      return 0;
    }
  }

  // Check if electricity readings can be calculated
  static bool canCalculateElectricity(String? previousText, String? currentText) {
    if (previousText == null || currentText == null) return false;
    if (previousText.isEmpty || currentText.isEmpty) return false;

    final prev = double.tryParse(previousText);
    final curr = double.tryParse(currentText);

    return prev != null && curr != null && curr >= prev;
  }

  // Calculate extra charges total from controllers
  static double calculateExtraChargesTotal(List<Map<String, dynamic>> charges) {
    try {
      double total = 0;
      for (var charge in charges) {
        String? amountText = charge['amount']?.text;
        if (amountText != null && amountText.isNotEmpty) {
          total += double.tryParse(amountText) ?? 0;
        }
      }
      return total;
    } catch (e) {
      print('Error calculating extra charges total: $e');
      return 0.0;
    }
  }

  // Generate bill month string
  static String generateBillMonth() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  // Format date for display
  static String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // Generate due date (10 days from generation)
  static DateTime generateDueDate({int daysFromNow = 10}) {
    return DateTime.now().add(Duration(days: daysFromNow));
  }

  // Debug bill data (moved from provider)
  static void debugBillData(Bill bill) {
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
        print(' - ${charge.label}: ₹${charge.amount}');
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

  // Validate bill data before creation
  static bool validateBillData({
    required double rentAmount,
    required double electricityAmount,
    required List<ExtraCharge> extraCharges,
    double? arrearAmount,
  }) {
    try {
      if (rentAmount <= 0) return false;
      if (electricityAmount < 0) return false;
      if (arrearAmount != null && arrearAmount < 0) return false;

      for (var charge in extraCharges) {
        if (charge.amount < 0) return false;
        if (charge.label.trim().isEmpty) return false;
      }

      return true;
    } catch (e) {
      print('Error validating bill data: $e');
      return false;
    }
  }
}