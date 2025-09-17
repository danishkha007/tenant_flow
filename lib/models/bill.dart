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
  final String status; // pending, partial, paid, overdue
  final DateTime? paymentDate; // Last payment date
  final double? paidAmount; // Total amount paid (sum of all payments)
  final double? remainingAmount;
  final ElectricityReading? electricityReading;
  final double? arrearAmount; // Amount carried from previous bill
  final DateTime? arrearPaidDate;
  final List<String> paymentIds; // List of payment IDs for this bill
  final double currentBillAmount; // Amount for current month only (excluding arrears)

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
  }) : currentBillAmount = currentBillAmount ??
      (rentAmount + electricityAmount + extraCharges.fold(0.0, (sum, charge) => sum + charge.amount));

  // Helper methods
  bool get hasArrear => arrearAmount != null && arrearAmount! > 0;
  bool get isArrearPaid => arrearPaidDate != null;
  bool get hasPayments => paymentIds.isNotEmpty;
  double get totalPaid => paidAmount ?? 0.0;
  double get totalRemaining => remainingAmount ?? 0.0;
  bool get isFullyPaid => status == 'paid';
  bool get isPartiallyPaid => status == 'partial';
  bool get isOverdue => status == 'overdue' || (status != 'paid' && dueDate.isBefore(DateTime.now()));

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