class OwnerSettings {
  final int ownerId;
  final num electricityPrice;
  final num waterPrice;
  final int billingDay;

  OwnerSettings({
    required this.ownerId,
    required this.electricityPrice,
    required this.waterPrice,
    required this.billingDay,
  });

  factory OwnerSettings.fromJson(Map<String, dynamic> json) => OwnerSettings(
    ownerId: json['ownerId'] as int,
    electricityPrice: json['electricityPrice'] as num,
    waterPrice: json['waterPrice'] as num,
    billingDay: json['billingDay'] as int,
  );
}

class UtilityBill {
  final int id;
  final int contractId;
  final int month;
  final int year;
  final num electricityOld;
  final num electricityNew;
  final num waterOld;
  final num waterNew;
  final num rentPrice;
  final num totalAmount;
  final bool sent;
  final String? receiptImageUrl;

  UtilityBill({
    required this.id,
    required this.contractId,
    required this.month,
    required this.year,
    required this.electricityOld,
    required this.electricityNew,
    required this.waterOld,
    required this.waterNew,
    required this.rentPrice,
    required this.totalAmount,
    required this.sent,
    this.receiptImageUrl,
  });

  factory UtilityBill.fromJson(Map<String, dynamic> json) => UtilityBill(
    id: json['id'] as int,
    contractId: json['contractId'] as int,
    month: json['month'] as int,
    year: json['year'] as int,
    electricityOld: json['electricityOld'] as num,
    electricityNew: json['electricityNew'] as num,
    waterOld: json['waterOld'] as num,
    waterNew: json['waterNew'] as num,
    rentPrice: json['rentPrice'] as num,
    totalAmount: json['totalAmount'] as num,
    sent: json['sent'] as bool,
    receiptImageUrl: json['receiptImageUrl'] as String?,
  );
}
