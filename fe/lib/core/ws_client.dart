import 'dart:convert';

import 'package:stomp_dart_client/stomp_dart_client.dart';

import 'constants.dart';
import 'token_storage.dart';

/// Boc STOMP client dung chung cho chat (H20/H26/H31/H34/H46) va signaling
/// WebRTC (H21/H35). Ket noi 1 lan sau khi dang nhap, huy khi dang xuat.
class AppWsClient {
  AppWsClient._();

  static final AppWsClient instance = AppWsClient._();

  StompClient? _client;
  bool get isConnected => _client?.connected ?? false;

  // Loi 7 - connect() tao 1 StompClient MOI moi lan duoc goi lai (sau khi mat
  // ket noi), nen subscription tren client cu khong con hop le. Cac man hinh
  // dang ky lang nghe (vd cuoc goi den) phai dang ky lai moi khi socket that
  // su (re)connect thanh cong thay vi chi 1 lan duy nhat luc app khoi dong.
  final List<void Function()> _connectListeners = [];

  void addConnectListener(void Function() cb) {
    _connectListeners.add(cb);
  }

  Future<void> connect() async {
    if (isConnected) return;
    final token = await TokenStorage.instance.readToken();
    if (token == null) return;

    _client = StompClient(
      config: StompConfig(
        url: AppConstants.wsUrl,
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        webSocketConnectHeaders: {'Authorization': 'Bearer $token'},
        // Loi 4 - dam bao tu ket noi lai nhanh (khong phu thuoc mac dinh cua
        // thu vien) sau khi mat mang tam thoi hoac app bi dua xuong nen.
        reconnectDelay: const Duration(milliseconds: 5000),
        onConnect: (_) {
          for (final cb in List<void Function()>.of(_connectListeners)) {
            cb();
          }
        },
        onWebSocketError: (dynamic error) {},
        onStompError: (frame) {},
      ),
    );
    _client!.activate();
  }

  void disconnect() {
    _client?.deactivate();
    _client = null;
  }

  /// destination vd "/user/queue/messages". Tra ve ham huy dang ky (unsubscribe).
  void Function()? subscribe(
    String destination,
    void Function(Map<String, dynamic> body) onData,
  ) {
    if (_client == null) return null;
    return _client!.subscribe(
      destination: destination,
      callback: (frame) {
        if (frame.body == null) return;
        onData(jsonDecode(frame.body!) as Map<String, dynamic>);
      },
    );
  }

  void send(String destination, Map<String, dynamic> body) {
    _client?.send(destination: destination, body: jsonEncode(body));
  }
}
