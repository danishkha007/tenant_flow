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
  });

  factory Tenant.fromJson(Map<String, dynamic> json) {
    return Tenant(
      id: json['id'].toString(),
      name: json['name'],
      phone: json['phone'],
      email: json['email'],
      roomNumber: json['roomNumber'],
      baseRent: json['baseRent'].toDouble(),
      moveInDate: DateTime.parse(json['moveInDate']),
      billingDate: json['billingDate'],
      currentRent: json['currentRent'].toDouble(),
      status: json['status'],
      lastElectricityReading: json['lastElectricityReading']?.toDouble(),
      pendingAmount: json['pendingAmount']?.toDouble(),
    );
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
    };
  }
}