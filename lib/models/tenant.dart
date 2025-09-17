import 'package:flutter/material.dart';

class Tenant {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String roomNumber;
  final double baseRent;
  final DateTime moveInDate;
  final int billingDate;
  final double currentRent;
  final String status;
  final double? lastElectricityReading;
  final double? pendingAmount;

  // New fields for consolidated tracking
  final double totalBilledAmount; // Total of all bills generated
  final double totalPaidAmount; // Total of all payments received
  final double totalOutstandingAmount; // Total amount still pending
  final DateTime? lastPaymentDate;
  final DateTime? lastBillDate;

  Tenant({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.roomNumber,
    required this.baseRent,
    required this.moveInDate,
    required this.billingDate,
    required this.currentRent,
    required this.status,
    this.lastElectricityReading,
    this.pendingAmount,
    this.totalBilledAmount = 0.0,
    this.totalPaidAmount = 0.0,
    this.totalOutstandingAmount = 0.0,
    this.lastPaymentDate,
    this.lastBillDate,
  });

  // Helper methods
  double get balanceAmount => totalBilledAmount - totalPaidAmount;
  bool get hasOutstanding => totalOutstandingAmount > 0;
  bool get isAdvancePaid => totalPaidAmount > totalBilledAmount;
  double get advanceAmount => isAdvancePaid ? totalPaidAmount - totalBilledAmount : 0.0;

  factory Tenant.fromJson(Map<String, dynamic> json) {
    try {
      return Tenant(
        id: json['id'].toString(),
        name: json['name'] ?? '',
        phone: json['phone'] ?? '',
        email: json['email'] ?? '',
        roomNumber: json['roomNumber'] ?? '',
        baseRent: (json['baseRent'] as num?)?.toDouble() ?? 0.0,
        moveInDate: json['moveInDate'] != null
            ? DateTime.parse(json['moveInDate'])
            : DateTime.now(),
        billingDate: json['billingDate'] ?? 1,
        currentRent: (json['currentRent'] as num?)?.toDouble() ?? 0.0,
        status: json['status'] ?? 'active',
        lastElectricityReading: (json['lastElectricityReading'] as num?)?.toDouble(),
        pendingAmount: (json['pendingAmount'] as num?)?.toDouble(),
        totalBilledAmount: (json['totalBilledAmount'] as num?)?.toDouble() ?? 0.0,
        totalPaidAmount: (json['totalPaidAmount'] as num?)?.toDouble() ?? 0.0,
        totalOutstandingAmount: (json['totalOutstandingAmount'] as num?)?.toDouble() ?? 0.0,
        lastPaymentDate: json['lastPaymentDate'] != null
            ? DateTime.parse(json['lastPaymentDate'])
            : null,
        lastBillDate: json['lastBillDate'] != null
            ? DateTime.parse(json['lastBillDate'])
            : null,
      );
    } catch (e) {
      print('Error parsing Tenant from JSON: $e');
      return Tenant(
        id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: json['name'] ?? '',
        phone: json['phone'] ?? '',
        email: json['email'] ?? '',
        roomNumber: json['roomNumber'] ?? '',
        baseRent: 0.0,
        moveInDate: DateTime.now(),
        billingDate: 1,
        currentRent: 0.0,
        status: 'active',
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'roomNumber': roomNumber,
      'baseRent': baseRent,
      'moveInDate': moveInDate.toIso8601String(),
      'billingDate': billingDate,
      'currentRent': currentRent,
      'status': status,
      'lastElectricityReading': lastElectricityReading,
      'pendingAmount': pendingAmount,
      'totalBilledAmount': totalBilledAmount,
      'totalPaidAmount': totalPaidAmount,
      'totalOutstandingAmount': totalOutstandingAmount,
      'lastPaymentDate': lastPaymentDate?.toIso8601String(),
      'lastBillDate': lastBillDate?.toIso8601String(),
    };
  }

  // Create a copy with updated values
  Tenant copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? roomNumber,
    double? baseRent,
    DateTime? moveInDate,
    int? billingDate,
    double? currentRent,
    String? status,
    double? lastElectricityReading,
    double? pendingAmount,
    double? totalBilledAmount,
    double? totalPaidAmount,
    double? totalOutstandingAmount,
    DateTime? lastPaymentDate,
    DateTime? lastBillDate,
  }) {
    return Tenant(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      roomNumber: roomNumber ?? this.roomNumber,
      baseRent: baseRent ?? this.baseRent,
      moveInDate: moveInDate ?? this.moveInDate,
      billingDate: billingDate ?? this.billingDate,
      currentRent: currentRent ?? this.currentRent,
      status: status ?? this.status,
      lastElectricityReading: lastElectricityReading ?? this.lastElectricityReading,
      pendingAmount: pendingAmount ?? this.pendingAmount,
      totalBilledAmount: totalBilledAmount ?? this.totalBilledAmount,
      totalPaidAmount: totalPaidAmount ?? this.totalPaidAmount,
      totalOutstandingAmount: totalOutstandingAmount ?? this.totalOutstandingAmount,
      lastPaymentDate: lastPaymentDate ?? this.lastPaymentDate,
      lastBillDate: lastBillDate ?? this.lastBillDate,
    );
  }

  @override
  String toString() {
    return 'Tenant(id: $id, name: $name, roomNumber: $roomNumber, currentRent: $currentRent, totalBilled: $totalBilledAmount, totalPaid: $totalPaidAmount, outstanding: $totalOutstandingAmount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Tenant && other.id == id;
  }

  @override
  int get hashCode {
    return id.hashCode;
  }
}

// Tenant Summary class for detailed views
class TenantSummary {
  final String tenantId;
  final String tenantName;
  final String roomNumber;
  final double totalBilled;
  final double totalPaid;
  final double outstandingAmount;
  final double advanceAmount;
  final int totalBills;
  final int paidBills;
  final int pendingBills;
  final int overdueBills;
  final DateTime? lastPaymentDate;
  final DateTime? lastBillDate;
  final DateTime? nextDueDate;

  TenantSummary({
    required this.tenantId,
    required this.tenantName,
    required this.roomNumber,
    required this.totalBilled,
    required this.totalPaid,
    required this.outstandingAmount,
    this.advanceAmount = 0.0,
    required this.totalBills,
    required this.paidBills,
    required this.pendingBills,
    required this.overdueBills,
    this.lastPaymentDate,
    this.lastBillDate,
    this.nextDueDate,
  });

  double get balanceAmount => totalBilled - totalPaid;
  bool get hasOutstanding => outstandingAmount > 0;
  bool get isAdvancePaid => totalPaid > totalBilled;
  double get paymentPercentage => totalBilled > 0 ? (totalPaid / totalBilled) * 100 : 0;

  String get statusText {
    if (isAdvancePaid) return 'Advance Paid';
    if (outstandingAmount == 0) return 'All Clear';
    if (overdueBills > 0) return 'Overdue';
    if (pendingBills > 0) return 'Pending';
    return 'Unknown';
  }

  Color get statusColor {
    if (isAdvancePaid) return Colors.blue;
    if (outstandingAmount == 0) return Colors.green;
    if (overdueBills > 0) return Colors.red;
    if (pendingBills > 0) return Colors.orange;
    return Colors.grey;
  }

  @override
  String toString() {
    return 'TenantSummary(tenantName: $tenantName, roomNumber: $roomNumber, totalBilled: $totalBilled, totalPaid: $totalPaid, outstanding: $outstandingAmount)';
  }
}