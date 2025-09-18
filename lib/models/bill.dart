class Bill {
  final String id;
  final String tenantId;
  final String billMonth;
  final double rentAmount;
  final double electricityAmount;
  final List<ExtraCharge> extraCharges;
  final double totalAmount;
  final DateTime generatedDate;
  final DateTime dueDate;
  final String status; // pending, partial, paid, overdue, arrear_settled, arrear_included
  final DateTime? paymentDate; // Last payment date
  final double? paidAmount; // Total amount paid (sum of all payments)
  final double? remainingAmount;
  final ElectricityReading? electricityReading;
  final double? arrearAmount; // Amount carried from previous bill
  final DateTime? arrearPaidDate;
  final List<String> paymentIds; // List of payment IDs for this bill
  final double currentBillAmount; // Amount for current month only (excluding arrears)

  // FIXED: Enhanced arrear tracking fields to prevent double billing
  final List<String> arrearBillIds; // Bills whose arrears are included in this bill
  final String? arrearSettledByBillId; // If this bill's arrear was settled by another bill
  final DateTime? arrearSettledDate; // When this bill's arrear was settled

  // CRITICAL NEW: Fields to prevent bill amount inflation
  final String? arrearIncludedInBillId; // If this bill's arrear is included in another bill
  final DateTime? arrearIncludedDate; // When this bill's arrear was included in another bill
  final double? arrearIncludedAmount; // Amount that was included as arrear in another bill

  Bill({
    required this.id,
    required this.tenantId,
    required this.billMonth,
    required this.rentAmount,
    required this.electricityAmount,
    required this.extraCharges,
    required this.totalAmount,
    required this.generatedDate,
    required this.dueDate,
    required this.status,
    this.paymentDate,
    this.paidAmount,
    this.remainingAmount,
    this.electricityReading,
    this.arrearAmount,
    this.arrearPaidDate,
    this.paymentIds = const [],
    double? currentBillAmount,
    this.arrearBillIds = const [],
    this.arrearSettledByBillId,
    this.arrearSettledDate,
    // NEW: Critical inflation prevention fields
    this.arrearIncludedInBillId,
    this.arrearIncludedDate,
    this.arrearIncludedAmount,
  }) : currentBillAmount = currentBillAmount ??
      (rentAmount + electricityAmount + extraCharges.fold(0.0, (sum, charge) => sum + charge.amount));

  // Enhanced helper methods with inflation prevention
  bool get hasArrear => arrearAmount != null && arrearAmount! > 0;
  bool get isArrearPaid => arrearPaidDate != null;
  bool get hasPayments => paymentIds.isNotEmpty;
  double get totalPaid => paidAmount ?? 0.0;
  double get totalRemaining => remainingAmount ?? 0.0;
  bool get isFullyPaid => status == 'paid';
  bool get isPartiallyPaid => status == 'partial';
  bool get isOverdue => status == 'overdue' || (status != 'paid' && status != 'arrear_settled' && status != 'arrear_included' && dueDate.isBefore(DateTime.now()));

  // CRITICAL: Enhanced arrear tracking with inflation prevention
  bool get isArrearSettledElsewhere => status == 'arrear_settled';
  bool get includesArrears => arrearBillIds.isNotEmpty;

  // NEW CRITICAL: Check if this bill's arrear is included in another bill (PREVENTS INFLATION)
  bool get isArrearIncludedElsewhere => status == 'arrear_included' || arrearIncludedInBillId != null;

  // CRITICAL: This bill should be excluded from total calculations if handled elsewhere
  bool get shouldExcludeFromTotals => status == 'arrearsettled' && arrearSettledByBillId != null;

  // CRITICAL: Get actual outstanding amount considering arrear inclusion
  double get actualOutstandingAmount {
    if (shouldExcludeFromTotals) return 0.0; // PREVENTS DOUBLE COUNTING
    if (isFullyPaid) return 0.0;
    return remainingAmount ?? totalAmount;
  }

  factory Bill.fromJson(Map<String, dynamic> json) {
    try {
      List<ExtraCharge> charges = [];
      if (json['extraCharges'] != null) {
        final chargesJson = json['extraCharges'] as List?;
        if (chargesJson != null) {
          charges = chargesJson
              .map((e) => ExtraCharge.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }

      ElectricityReading? reading;
      if (json['electricityReading'] != null) {
        reading = ElectricityReading.fromJson(
            json['electricityReading'] as Map<String, dynamic>);
      }

      List<String> paymentIds = [];
      if (json['paymentIds'] != null) {
        paymentIds = (json['paymentIds'] as List).cast<String>();
      }

      // FIXED: Parse arrear tracking fields
      List<String> arrearBillIds = [];
      if (json['arrearBillIds'] != null) {
        arrearBillIds = (json['arrearBillIds'] as List).cast<String>();
      }

      return Bill(
        id: json['id']?.toString() ?? '',
        tenantId: json['tenantId']?.toString() ?? '',
        billMonth: json['billMonth']?.toString() ?? '',
        rentAmount: (json['rentAmount'] as num?)?.toDouble() ?? 0.0,
        electricityAmount: (json['electricityAmount'] as num?)?.toDouble() ?? 0.0,
        extraCharges: charges,
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
        generatedDate: json['generatedDate'] != null
            ? DateTime.parse(json['generatedDate'])
            : DateTime.now(),
        dueDate: json['dueDate'] != null
            ? DateTime.parse(json['dueDate'])
            : DateTime.now().add(Duration(days: 10)),
        status: json['status']?.toString() ?? 'pending',
        paymentDate: json['paymentDate'] != null
            ? DateTime.parse(json['paymentDate'])
            : null,
        paidAmount: (json['paidAmount'] as num?)?.toDouble(),
        remainingAmount: (json['remainingAmount'] as num?)?.toDouble(),
        electricityReading: reading,
        arrearAmount: (json['arrearAmount'] as num?)?.toDouble(),
        arrearPaidDate: json['arrearPaidDate'] != null
            ? DateTime.parse(json['arrearPaidDate'])
            : null,
        paymentIds: paymentIds,
        currentBillAmount: (json['currentBillAmount'] as num?)?.toDouble(),
        arrearBillIds: arrearBillIds,
        arrearSettledByBillId: json['arrearSettledByBillId']?.toString(),
        arrearSettledDate: json['arrearSettledDate'] != null
            ? DateTime.parse(json['arrearSettledDate'])
            : null,
        // NEW CRITICAL: Parse arrear inclusion fields to prevent inflation
        arrearIncludedInBillId: json['arrearIncludedInBillId']?.toString(),
        arrearIncludedDate: json['arrearIncludedDate'] != null
            ? DateTime.parse(json['arrearIncludedDate'])
            : null,
        arrearIncludedAmount: (json['arrearIncludedAmount'] as num?)?.toDouble(),
      );
    } catch (e) {
      print('Error parsing Bill from JSON: $e');
      return Bill(
        id: json['id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        tenantId: json['tenantId']?.toString() ?? '',
        billMonth: json['billMonth']?.toString() ?? '',
        rentAmount: 0.0,
        electricityAmount: 0.0,
        extraCharges: [],
        totalAmount: 0.0,
        generatedDate: DateTime.now(),
        dueDate: DateTime.now().add(Duration(days: 10)),
        status: 'pending',
      );
    }
  }

  Map<String, dynamic> toJson() {
    try {
      return {
        'id': id,
        'tenantId': tenantId,
        'billMonth': billMonth,
        'rentAmount': rentAmount,
        'electricityAmount': electricityAmount,
        'extraCharges': extraCharges.map((e) => e.toJson()).toList(),
        'totalAmount': totalAmount,
        'generatedDate': generatedDate.toIso8601String(),
        'dueDate': dueDate.toIso8601String(),
        'status': status,
        'paymentDate': paymentDate?.toIso8601String(),
        'paidAmount': paidAmount,
        'remainingAmount': remainingAmount,
        'electricityReading': electricityReading?.toJson(),
        'arrearAmount': arrearAmount,
        'arrearPaidDate': arrearPaidDate?.toIso8601String(),
        'paymentIds': paymentIds,
        'currentBillAmount': currentBillAmount,
        'arrearBillIds': arrearBillIds,
        'arrearSettledByBillId': arrearSettledByBillId,
        'arrearSettledDate': arrearSettledDate?.toIso8601String(),
        // NEW CRITICAL: Include arrear inclusion fields to prevent inflation
        'arrearIncludedInBillId': arrearIncludedInBillId,
        'arrearIncludedDate': arrearIncludedDate?.toIso8601String(),
        'arrearIncludedAmount': arrearIncludedAmount,
      };
    } catch (e) {
      print('Error converting Bill to JSON: $e');
      return {
        'id': id,
        'tenantId': tenantId,
        'billMonth': billMonth,
        'rentAmount': rentAmount,
        'electricityAmount': electricityAmount,
        'extraCharges': [],
        'totalAmount': totalAmount,
        'generatedDate': generatedDate.toIso8601String(),
        'dueDate': dueDate.toIso8601String(),
        'status': status,
      };
    }
  }

  // FIXED: Enhanced copy method with arrear settlement
  Bill copyWithArrearSettlement({
    String? status,
    String? arrearSettledByBillId,
    DateTime? arrearSettledDate,
  }) {
    return Bill(
      id: id,
      tenantId: tenantId,
      billMonth: billMonth,
      rentAmount: rentAmount,
      electricityAmount: electricityAmount,
      extraCharges: extraCharges,
      totalAmount: totalAmount,
      generatedDate: generatedDate,
      dueDate: dueDate,
      status: status ?? this.status,
      paymentDate: paymentDate,
      paidAmount: paidAmount,
      remainingAmount: remainingAmount,
      electricityReading: electricityReading,
      arrearAmount: arrearAmount,
      arrearPaidDate: arrearPaidDate,
      paymentIds: paymentIds,
      currentBillAmount: currentBillAmount,
      arrearBillIds: arrearBillIds,
      arrearSettledByBillId: arrearSettledByBillId ?? this.arrearSettledByBillId,
      arrearSettledDate: arrearSettledDate ?? this.arrearSettledDate,
      arrearIncludedInBillId: arrearIncludedInBillId,
      arrearIncludedDate: arrearIncludedDate,
      arrearIncludedAmount: arrearIncludedAmount,
    );
  }

  // NEW CRITICAL: Copy method with arrear inclusion capability (PREVENTS INFLATION)
  Bill copyWithArrearInclusion({
    String? status,
    String? arrearIncludedInBillId,
    DateTime? arrearIncludedDate,
    double? arrearIncludedAmount,
  }) {
    return Bill(
      id: id,
      tenantId: tenantId,
      billMonth: billMonth,
      rentAmount: rentAmount,
      electricityAmount: electricityAmount,
      extraCharges: extraCharges,
      totalAmount: totalAmount,
      generatedDate: generatedDate,
      dueDate: dueDate,
      status: status ?? this.status,
      paymentDate: paymentDate,
      paidAmount: paidAmount,
      remainingAmount: remainingAmount,
      electricityReading: electricityReading,
      arrearAmount: arrearAmount,
      arrearPaidDate: arrearPaidDate,
      paymentIds: paymentIds,
      currentBillAmount: currentBillAmount,
      arrearBillIds: arrearBillIds,
      arrearSettledByBillId: arrearSettledByBillId,
      arrearSettledDate: arrearSettledDate,
      // CRITICAL: Set arrear inclusion details
      arrearIncludedInBillId: arrearIncludedInBillId ?? this.arrearIncludedInBillId,
      arrearIncludedDate: arrearIncludedDate ?? this.arrearIncludedDate,
      arrearIncludedAmount: arrearIncludedAmount ?? this.arrearIncludedAmount,
    );
  }

  @override
  String toString() {
    return 'Bill(id: $id, month: $billMonth, tenant: $tenantId, total: $totalAmount, status: $status, shouldExclude: $shouldExcludeFromTotals)';
  }
}

class ExtraCharge {
  final String label;
  final double amount;

  ExtraCharge({
    required this.label,
    required this.amount,
  });

  factory ExtraCharge.fromJson(Map<String, dynamic> json) {
    try {
      return ExtraCharge(
        label: json['label']?.toString() ?? 'Unknown Charge',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      );
    } catch (e) {
      print('Error parsing ExtraCharge from JSON: $e');
      return ExtraCharge(
        label: 'Unknown Charge',
        amount: 0.0,
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'amount': amount,
    };
  }

  @override
  String toString() {
    return 'ExtraCharge(label: $label, amount: $amount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExtraCharge &&
        other.label == label &&
        other.amount == amount;
  }

  @override
  int get hashCode {
    return label.hashCode ^ amount.hashCode;
  }
}

class ElectricityReading {
  final double previousReading;
  final double currentReading;
  final double unitsConsumed;
  final double ratePerUnit;

  ElectricityReading({
    required this.previousReading,
    required this.currentReading,
    required this.unitsConsumed,
    required this.ratePerUnit,
  });

  factory ElectricityReading.fromJson(Map<String, dynamic> json) {
    try {
      final previous = (json['previousReading'] as num?)?.toDouble() ?? 0.0;
      final current = (json['currentReading'] as num?)?.toDouble() ?? 0.0;
      final rate = (json['ratePerUnit'] as num?)?.toDouble() ?? 0.0;

      return ElectricityReading(
        previousReading: previous,
        currentReading: current,
        unitsConsumed:
        (json['unitsConsumed'] as num?)?.toDouble() ?? (current - previous),
        ratePerUnit: rate,
      );
    } catch (e) {
      print('Error parsing ElectricityReading from JSON: $e');
      return ElectricityReading(
        previousReading: 0.0,
        currentReading: 0.0,
        unitsConsumed: 0.0,
        ratePerUnit: 0.0,
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'previousReading': previousReading,
      'currentReading': currentReading,
      'unitsConsumed': unitsConsumed,
      'ratePerUnit': ratePerUnit,
    };
  }

  @override
  String toString() {
    return 'ElectricityReading(previous: $previousReading, current: $currentReading, units: $unitsConsumed, rate: $ratePerUnit)';
  }
}