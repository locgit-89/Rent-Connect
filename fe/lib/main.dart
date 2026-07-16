import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_theme.dart';
import 'core/route_observer.dart';
import 'core/ws_client.dart';
import 'features/auth/home_screen.dart';
import 'features/calling/call_screen.dart';
import 'features/map/map_screen.dart';
import 'state/auth_provider.dart';
import 'state/call_repository.dart';
import 'state/message_repository.dart';
import 'state/unread_messages_provider.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(const ProviderScope(child: RentFullApp()));
}

class RentFullApp extends StatelessWidget {
  const RentFullApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: [routeObserver],
      title: 'RentFull',
      debugShowCheckedModeBanner: false,
      // Chi dung 1 theme sang (xanh lam) cho toan app - nhieu mau nen/chu
      // trong cac man hinh duoc chon thu cong gia dinh nen sang, khong theo
      // system dark mode de tranh vo tinh tao to hop tuong phan thap (vd
      // bubble tin nhan nhat mau + chu trang khi thiet bi bat dark mode).
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      home: const RootScreen(),
    );
  }
}

/// H1 (guest) hoac H8 (da dang nhap), tuy thuoc trang thai xac thuc da khoi phuc tu token luu san.
/// Cung dang ky lang nghe cuoc goi den toan cuc (H21/H35) de hien CallScreen bat ky luc nao.
class RootScreen extends ConsumerStatefulWidget {
  const RootScreen({super.key});

  @override
  ConsumerState<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends ConsumerState<RootScreen>
    with WidgetsBindingObserver {
  void Function()? _unsubscribeIncomingCall;
  void Function()? _unsubscribeCallEnded;
  void Function()? _unsubscribeMessages;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Loi 7 - dang ky 1 lan duy nhat cho ca vong doi app: addConnectListener
    // tu goi lai callback nay moi khi socket (re)connect thanh cong (ke ca
    // sau khi mat mang/app bi dua xuong nen roi quay lai, luc do AppWsClient
    // tao StompClient MOI nen subscription cu khong con hop le nua), va goi
    // ngay neu socket da ket noi san tu truoc khi listener nay duoc dang ky.
    AppWsClient.instance.addConnectListener(_subscribeIncomingCall);
  }

  /// Loi 4 - app bi dua xuong nen co the lam WebSocket bi he dieu hanh ngat
  /// ngam; khi quay lai foreground phai chu dong ket noi lai va dong bo badge
  /// ngay, khong doi den khi co su kien moi.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(authControllerProvider) is AuthLoggedIn) {
      AppWsClient.instance.connect().then((_) {
        _refreshUnreadMessages();
        _refreshMissedCalls();
      });
    }
  }

  void _subscribeIncomingCall() {
    _unsubscribeIncomingCall = AppWsClient.instance.subscribe(
      '/user/queue/call-incoming',
      (body) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => CallScreen(
              isIncoming: true,
              incomingCallId: body['id'] as int,
              receiverId: body['callerId'] as int,
              receiverName: body['callerName'] as String,
            ),
          ),
        );
        _refreshMissedCalls();
      },
    );
    _unsubscribeCallEnded = AppWsClient.instance.subscribe(
      '/user/queue/call-ended',
      (_) => _refreshMissedCalls(),
    );
    _subscribeMessages();
    _refreshUnreadMessages();
    _refreshMissedCalls();
  }

  /// Lang nghe tin nhan toan cuc, khong phu thuoc man hinh nao dang mo -
  /// sua Loi 2 (B khong biet co tin moi neu dang o man hinh khac ChatScreen).
  void _subscribeMessages() {
    // Khong dung ??= nua - phai dang ky lai moi lan (moi StompClient moi sau
    // reconnect), khong chi 1 lan duy nhat.
    _unsubscribeMessages = AppWsClient.instance.subscribe(
      '/user/queue/messages',
      (_) => _refreshUnreadMessages(),
    );
  }

  void _refreshUnreadMessages() {
    MessageRepository.unreadCount().then((v) {
      if (mounted) ref.read(unreadMessagesProvider.notifier).state = v;
    });
  }

  void _refreshMissedCalls() {
    CallRepository.missedCount().then((v) {
      if (mounted) ref.read(missedCallsProvider.notifier).state = v;
    });
  }

  void _unsubscribe() {
    _unsubscribeIncomingCall?.call();
    _unsubscribeIncomingCall = null;
    _unsubscribeCallEnded?.call();
    _unsubscribeCallEnded = null;
    _unsubscribeMessages?.call();
    _unsubscribeMessages = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    // Loi 7 - dang ky lang nghe cuoc goi den gio nam trong initState() (xem
    // ghi chu o do), tu dong chay lai moi khi socket (re)connect. O day chi
    // con can huy dang ky khi dang xuat.
    if (authState is AuthLoggedOut) {
      _unsubscribe();
    }

    return switch (authState) {
      AuthUnknown() => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      AuthLoggedOut() => const MapScreen(),
      AuthLoggedIn() => const HomeScreen(),
    };
  }
}
