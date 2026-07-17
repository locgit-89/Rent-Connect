class ContractTemp {
  final int id;
  final int roomId;
  final String roomTitle;
  final String roomAddress;
  final int ownerId;
  final int? tenantId;
  final String tenantName;
  final String tenantPhone;
  final num price;
  final num? deposit;
  final String? note;
  final num? electricityPrice;
  final num? waterPrice;
  final num lastElectricityReading;
  final num lastWaterReading;
  final DateTime moveInDate;
  final int? durationMonths;
  final String actionType; // CREATE | AMEND
  final int? targetContractId;
  final bool updating;
  final DateTime createdAt;

  ContractTemp({
    required this.id,
    required this.roomId,
    required this.roomTitle,
    required this.roomAddress,
    required this.ownerId,
    this.tenantId,
    required this.tenantName,
    required this.tenantPhone,
    required this.price,
    this.deposit,
    this.note,
    this.electricityPrice,
    this.waterPrice,
    this.lastElectricityReading = 0,
    this.lastWaterReading = 0,
    required this.moveInDate,
    this.durationMonths,
    required this.actionType,
    this.targetContractId,
    required this.updating,
    required this.createdAt,
  });

  factory ContractTemp.fromJson(Map<String, dynamic> json) => ContractTemp(
    id: json['id'] as int,
    roomId: json['roomId'] as int,
    roomTitle: json['roomTitle'] as String,
    roomAddress: json['roomAddress'] as String,
    ownerId: json['ownerId'] as int,
    tenantId: json['tenantId'] as int?,
    tenantName: json['tenantName'] as String,
    tenantPhone: json['tenantPhone'] as String,
    price: json['price'] as num,
    deposit: json['deposit'] as num?,
    note: json['note'] as String?,
    electricityPrice: json['electricityPrice'] as num?,
    waterPrice: json['waterPrice'] as num?,
    lastElectricityReading: json['lastElectricityReading'] as num? ?? 0,
    lastWaterReading: json['lastWaterReading'] as num? ?? 0,
    moveInDate: DateTime.parse(json['moveInDate'] as String),
    durationMonths: json['durationMonths'] as int?,
    actionType: json['actionType'] as String,
    targetContractId: json['targetContractId'] as int?,
    updating: json['updating'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
  );
}

class Contract {
  final int id;
  final int roomId;
  final String roomTitle;
  final String roomAddress;
  final int ownerId;
  final String ownerName;
  final int tenantId;
  final String tenantName;
  final String tenantPhone;
  final num price;
  final num? deposit;
  final String? note;
  final num? electricityPrice;
  final num? waterPrice;
  final num lastElectricityReading;
  final num lastWaterReading;
  final DateTime moveInDate;
  final int? durationMonths;
  final DateTime? endDate;
  final String status; // ACTIVE | ENDED
  final DateTime startedAt;
  final DateTime? endedAt;

  Contract({
    required this.id,
    required this.roomId,
    required this.roomTitle,
    required this.roomAddress,
    required this.ownerId,
    required this.ownerName,
    required this.tenantId,
    required this.tenantName,
    required this.tenantPhone,
    required this.price,
    this.deposit,
    this.note,
    this.electricityPrice,
    this.waterPrice,
    this.lastElectricityReading = 0,
    this.lastWaterReading = 0,
    required this.moveInDate,
    this.durationMonths,
    this.endDate,
    required this.status,
    required this.startedAt,
    this.endedAt,
  });

  factory Contract.fromJson(Map<String, dynamic> json) => Contract(
    id: json['id'] as int,
    roomId: json['roomId'] as int,
    roomTitle: json['roomTitle'] as String,
    roomAddress: json['roomAddress'] as String,
    ownerId: json['ownerId'] as int,
    ownerName: json['ownerName'] as String,
    tenantId: json['tenantId'] as int,
    tenantName: json['tenantName'] as String,
    tenantPhone: json['tenantPhone'] as String,
    price: json['price'] as num,
    deposit: json['deposit'] as num?,
    note: json['note'] as String?,
    electricityPrice: json['electricityPrice'] as num?,
    waterPrice: json['waterPrice'] as num?,
    lastElectricityReading: json['lastElectricityReading'] as num? ?? 0,
    lastWaterReading: json['lastWaterReading'] as num? ?? 0,
    moveInDate: DateTime.parse(json['moveInDate'] as String),
    durationMonths: json['durationMonths'] as int?,
    endDate: json['endDate'] != null
        ? DateTime.parse(json['endDate'] as String)
        : null,
    status: json['status'] as String,
    startedAt: DateTime.parse(json['startedAt'] as String).toLocal(),
    endedAt: json['endedAt'] != null
        ? DateTime.parse(json['endedAt'] as String).toLocal()
        : null,
  );
}
