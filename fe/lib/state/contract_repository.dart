import '../core/api_client.dart';
import '../models/contract.dart';

/// H16/H27A/H27B/H33/H36B/H37/H41/H43 - luong hop dong.
class ContractRepository {
  static Future<List<Contract>> myTenantContracts() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/contracts/mine'),
    (data) => (data as List<dynamic>)
        .map((e) => Contract.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<Contract> getContract(int id) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/contracts/$id'),
    (data) => Contract.fromJson(data as Map<String, dynamic>),
  );

  static Future<Contract?> activeContractOfRoom(int roomId) async {
    try {
      return await unwrapApi(
        () => ApiClient.instance.dio.get('/api/rooms/$roomId/active-contract'),
        (data) => Contract.fromJson(data as Map<String, dynamic>),
      );
    } catch (_) {
      return null;
    }
  }

  /// H33 - chu nha bat "Da cho thue". electricityPrice/waterPrice (yeu cau 7):
  /// null = dung gia mac dinh cua chu nha o H40. durationMonths null = thue
  /// vo thoi han, khong tu dong gia han.
  static Future<ContractTemp> createRent(
    int roomId, {
    required String tenantName,
    required String tenantPhone,
    required num price,
    num? deposit,
    String? note,
    num? electricityPrice,
    num? waterPrice,
    num? electricityReading,
    num? waterReading,
    required DateTime moveInDate,
    int? durationMonths,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/rooms/$roomId/contracts',
      data: {
        'tenantName': tenantName,
        'tenantPhone': tenantPhone,
        'price': price,
        'deposit': deposit,
        'note': note,
        'electricityPrice': electricityPrice,
        'waterPrice': waterPrice,
        'electricityReading': electricityReading,
        'waterReading': waterReading,
        'moveInDate':
            '${moveInDate.year.toString().padLeft(4, '0')}-${moveInDate.month.toString().padLeft(2, '0')}-${moveInDate.day.toString().padLeft(2, '0')}',
        'durationMonths': durationMonths,
      },
    ),
    (data) => ContractTemp.fromJson(data as Map<String, dynamic>),
  );

  /// Yeu cau 6 - H37 "Gia han hop dong" thu cong (thay the amend cu), chi
  /// duoc phep khi hop dong da het han. Nguoi thue giu nguyen, chi cac gia
  /// tri nay duoc sua qua man hinh H33 mo lai.
  static Future<ContractTemp> renew(
    int contractId, {
    required num price,
    num? deposit,
    String? note,
    num? electricityPrice,
    num? waterPrice,
    num? electricityReading,
    num? waterReading,
    required DateTime moveInDate,
    required int durationMonths,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/contracts/$contractId/renew',
      data: {
        'price': price,
        'deposit': deposit,
        'note': note,
        'electricityPrice': electricityPrice,
        'waterPrice': waterPrice,
        'electricityReading': electricityReading,
        'waterReading': waterReading,
        'moveInDate':
            '${moveInDate.year.toString().padLeft(4, '0')}-${moveInDate.month.toString().padLeft(2, '0')}-${moveInDate.day.toString().padLeft(2, '0')}',
        'durationMonths': durationMonths,
      },
    ),
    (data) => ContractTemp.fromJson(data as Map<String, dynamic>),
  );

  /// H41 - tat "Da cho thue".
  static Future<Contract> end(int contractId) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/contracts/$contractId/end'),
    (data) => Contract.fromJson(data as Map<String, dynamic>),
  );

  /// H36B - danh sach yeu cau hop dong cua chu nha dang cho khach xac nhan.
  static Future<List<ContractTemp>> myPendingTemps() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/contract-temps/mine'),
    (data) => (data as List<dynamic>)
        .map((e) => ContractTemp.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<ContractTemp> getTemp(int tempId) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/contract-temps/$tempId'),
    (data) => ContractTemp.fromJson(data as Map<String, dynamic>),
  );

  /// H27A/H27B - khach thue xac nhan.
  static Future<Contract> confirmTemp(int tempId) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/contract-temps/$tempId/confirm'),
    (data) => Contract.fromJson(data as Map<String, dynamic>),
  );

  static Future<void> cancelTemp(int tempId) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/contract-temps/$tempId/cancel'),
    (_) {},
  );

  /// Yeu cau 11 - chu nha bat dau sua lai hop dong dang "Cho xac nhan".
  static Future<ContractTemp> startEdit(int tempId) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/contract-temps/$tempId/start-edit'),
    (data) => ContractTemp.fromJson(data as Map<String, dynamic>),
  );

  static Future<ContractTemp> saveEdit(
    int tempId, {
    required String tenantName,
    required String tenantPhone,
    required num price,
    num? deposit,
    String? note,
    num? electricityPrice,
    num? waterPrice,
    required DateTime moveInDate,
    int? durationMonths,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/contract-temps/$tempId/save-edit',
      data: {
        'tenantName': tenantName,
        'tenantPhone': tenantPhone,
        'price': price,
        'deposit': deposit,
        'note': note,
        'electricityPrice': electricityPrice,
        'waterPrice': waterPrice,
        'moveInDate':
            '${moveInDate.year.toString().padLeft(4, '0')}-${moveInDate.month.toString().padLeft(2, '0')}-${moveInDate.day.toString().padLeft(2, '0')}',
        'durationMonths': durationMonths,
      },
    ),
    (data) => ContractTemp.fromJson(data as Map<String, dynamic>),
  );

  static Future<void> cancelEdit(int tempId) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/contract-temps/$tempId/cancel-edit'),
    (_) {},
  );
}
