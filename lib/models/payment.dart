import 'package:flutter/material.dart';

class Payment {
  final String id;
  final String billId;
  final String tenantId;
  final double amount;
  final DateTime paymentDate;
  final String paymentMethod; // cash, online, cheque, etc.
  final String? notes;
  final String status; // confirmed, pending, cancelled

  // FIXED: Added arrear settlement tracking
  final String? arrearSettlementType; // 'current_bill', 'arrear_settlement', 'partial_arrear'
  final List<String> settledBillIds; // List of bill IDs this payment settled

  Payment({
    required this.id,
    required this.billId,
    required this.tenantId,
    required this.amount,
    required this.paymentDate,
    this.paymentMethod = 'cash',
    this.notes,
    this.status = 'confirmed',
    this.arrearSettlementType,
    this.settledBillIds = const [],
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    try {
      // FIXED: Parse arrear settlement fields
      List<String> settledBillIds = [];
      if (json['settledBillIds'] != null) {
        settledBillIds = (json['settledBillIds'] as List).cast<String>();
      }

      return Payment(
        id: json['id']?.toString() ?? '',
        billId: json['billId']?.toString() ?? '',
        tenantId: json['tenantId']?.toString() ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        paymentDate: json['paymentDate'] != null
            ? DateTime.parse(json['paymentDate'])
            : DateTime.now(),
        paymentMethod: json['paymentMethod']?.toString() ?? 'cash',
        notes: json['notes']?.toString(),
        status: json['status']?.toString() ?? 'confirmed',
        arrearSettlementType: json['arrearSettlementType']?.toString(),
        settledBillIds: settledBillIds,
      );
    } catch (e) {
      print('Error parsing Payment from JSON: $e');
      return Payment(
        id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
        billId: json['billId']?.toString() ?? '',
        tenantId: json['tenantId']?.toString() ?? '',
        amount: 0.0,
        paymentDate: DateTime.now(),
      );
    }
  }

  Map<String, dynamic> toJson() {
    try {
      return {
        'id': id,
        'billId': billId,
        'tenantId': tenantId,
        'amount': amount,
        'paymentDate': paymentDate.toIso8601String(),
        'paymentMethod': paymentMethod,
        'notes': notes,
        'status': status,
        'arrearSettlementType': arrearSettlementType,
        'settledBillIds': settledBillIds,
      };
    } catch (e) {
      print('Error converting Payment to JSON: $e');
      return {
        'id': id,
        'billId': billId,
        'tenantId': tenantId,
        'amount': amount,
        'paymentDate': paymentDate.toIso8601String(),
        'paymentMethod': paymentMethod,
        'status': status,
      };
    }
  }

  // FIXED: Helper methods for arrear settlement tracking
  bool get isArrearSettlement => arrearSettlementType != null;
  bool get settledMultipleBills => settledBillIds.length > 1;

  // Create a copy with updated settlement information
  Payment copyWithSettlement({
    String? arrearSettlementType,
    List<String>? settledBillIds,
  }) {
    return Payment(
      id: id,
      billId: billId,
      tenantId: tenantId,
      amount: amount,
      paymentDate: paymentDate,
      paymentMethod: paymentMethod,
      notes: notes,
      status: status,
      arrearSettlementType: arrearSettlementType ?? this.arrearSettlementType,
      settledBillIds: settledBillIds ?? this.settledBillIds,
    );
  }

  @override
  String toString() {
    return 'Payment(id: $id, amount: $amount, date: $paymentDate, method: $paymentMethod, arrearType: $arrearSettlementType)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Payment &&
        other.id == id &&
        other.billId == billId &&
        other.tenantId == tenantId &&
        other.amount == amount &&
        other.paymentDate == paymentDate;
  }

  @override
  int get hashCode {
    return id.hashCode ^
    billId.hashCode ^
    tenantId.hashCode ^
    amount.hashCode ^
    paymentDate.hashCode;
  }
}