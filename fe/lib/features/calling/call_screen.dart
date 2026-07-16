import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/ws_client.dart';
import '../../state/call_repository.dart';

/// H21/H35 (goi di), H47 (nhan cuoc goi den) va H48 (dang trong cuoc goi) -
/// WebRTC that, signaling qua STOMP. Dung chung 1 State cho ca 3 giao dien vi
/// ca 3 deu thao tac tren cung 1 RTCPeerConnection/MediaStream - tach thanh
/// nhieu widget rieng se phai truyen cac object WebRTC nay qua Navigator,
/// rui ro hon nhieu so voi chi doi UI hien thi theo trang thai cuoc goi.
/// STUN cong khai cua Google + TURN mien phi cong khai cua Open Relay Project
/// (xem CLAUDE.md goc) - can thiet khi 2 may o 2 mang khac nhau (vd may ao va
/// dien thoai that) vi STUN don thuan khong xuyen qua duoc moi loai NAT.
class CallScreen extends StatefulWidget {
  final int receiverId;
  final String receiverName;
  final bool isIncoming;
  final int? incomingCallId;

  const CallScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    this.isIncoming = false,
    this.incomingCallId,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  static const _iceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      // TURN mien phi cong khai (Open Relay Project) - can cho truong hop 2
      // thiet bi o 2 mang khac nhau ma STUN khong the xuyen NAT duoc.
      {'urls': 'stun:openrelay.metered.ca:80'},
      {
        'urls': 'turn:openrelay.metered.ca:80',
        'username': 'openrelayproject',
        'credential': 'openrelayproject',
      },
      {
        'urls': 'turn:openrelay.metered.ca:443',
        'username': 'openrelayproject',
        'credential': 'openrelayproject',
      },
      {
        'urls': 'turn:openrelay.metered.ca:443?transport=tcp',
        'username': 'openrelayproject',
        'credential': 'openrelayproject',
      },
    ],
  };

  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  int? _callId;
  void Function()? _unsubscribe;
  Timer? _timer;
  int _seconds = 0;
  String _status = 'Connecting...';
  Map<String, dynamic>? _pendingOffer;
  final List<RTCIceCandidate> _pendingCandidates = [];
  bool _ended = false;
  bool _speakerOn = false;

  @override
  void initState() {
    super.initState();
    _unsubscribe = AppWsClient.instance.subscribe(
      '/user/queue/call-signal',
      _onSignal,
    );
    if (widget.isIncoming) {
      _callId = widget.incomingCallId;
    } else {
      _startOutgoing();
    }
  }

  Future<void> _startOutgoing() async {
    await Permission.microphone.request();
    final call = await CallRepository.initiate(widget.receiverId);
    _callId = call.id;
    await _setupPeerConnection();
    final offer = await _pc!.createOffer({'offerToReceiveAudio': 1});
    await _pc!.setLocalDescription(offer);
    AppWsClient.instance.send('/app/call.signal', {
      'callId': _callId,
      'toUserId': widget.receiverId,
      'type': 'offer',
      'data': {'sdp': offer.sdp, 'type': offer.type},
    });
    if (mounted) setState(() => _status = 'Ringing...');
  }

  /// H47 - "Chap nhan": thiet lap ket noi WebRTC, sau khi xong man hinh tu
  /// dong chuyen sang H48 (build() chuyen dua theo _timer != null).
  ///
  /// Loi 2 - truoc day toan bo buoc nay (ke ca lenh REST CallRepository.answer,
  /// chi de cap nhat lich su cuoc goi) nam chung 1 try/catch: bat ky loi nao,
  /// ke ca rieng lenh REST do that bai vi mang, cung lam roi vao _decline() ->
  /// B bi day ve man hinh truoc thay vi sang H48. Gio tach rieng: phan WebRTC
  /// (quan trong, quyet dinh cuoc goi co chay duoc khong) moi o trong try/catch;
  /// chuyen sang H48 ngay sau khi gui duoc tin hieu "answer"; lenh REST chuyen
  /// ra ngoai, loi cua no khong con anh huong toi UI/cuoc goi nua.
  Future<void> _answer() async {
    if (_pendingOffer == null) return;
    try {
      await Permission.microphone.request();
      await _setupPeerConnection();
      await _pc!.setRemoteDescription(
        RTCSessionDescription(
          _pendingOffer!['sdp'] as String,
          _pendingOffer!['type'] as String,
        ),
      );
      for (final c in _pendingCandidates) {
        await _pc!.addCandidate(c);
      }
      _pendingCandidates.clear();

      final answer = await _pc!.createAnswer();
      await _pc!.setLocalDescription(answer);
      AppWsClient.instance.send('/app/call.signal', {
        'callId': _callId,
        'toUserId': widget.receiverId,
        'type': 'answer',
        'data': {'sdp': answer.sdp, 'type': answer.type},
      });
    } catch (_) {
      // Khong thiet lap duoc ket noi WebRTC (vd tu choi quyen mic) - bao cho
      // dau ben kia biet (qua _decline()) thay vi treo hoac im lang bien mat.
      _decline();
      return;
    }
    _startTimer();
    if (mounted) setState(() => _status = 'In call');
    if (_callId != null) {
      try {
        await CallRepository.answer(_callId!);
      } catch (_) {
        // Chi la cap nhat lich su cuoc goi - loi mang o day khong duoc lam
        // rot ca cuoc goi dang dien ra binh thuong.
      }
    }
  }

  Future<void> _setupPeerConnection() async {
    _pc = await createPeerConnection(_iceServers);
    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': false,
    });
    for (final track in _localStream!.getTracks()) {
      await _pc!.addTrack(track, _localStream!);
    }
    _pc!.onIceCandidate = (candidate) {
      if (candidate.candidate == null) return;
      AppWsClient.instance.send('/app/call.signal', {
        'callId': _callId,
        'toUserId': widget.receiverId,
        'type': 'ice-candidate',
        'data': {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      });
    };
    _pc!.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _startTimer();
        if (mounted) setState(() => _status = 'In call');
      }
    };
  }

  void _onSignal(Map<String, dynamic> body) async {
    final type = body['type'] as String?;
    final data = body['data'] as Map<String, dynamic>?;
    switch (type) {
      case 'offer':
        setState(() => _pendingOffer = data);
        break;
      case 'answer':
        if (_pc != null && data != null) {
          await _pc!.setRemoteDescription(
            RTCSessionDescription(
              data['sdp'] as String,
              data['type'] as String,
            ),
          );
          // Loi 2 - truoc day phia goi (A) chi chuyen sang H48 khi
          // onConnectionState bao Connected (phu thuoc ICE/TURN, co the
          // cham/khong on dinh). Nhan duoc "answer" nghia la B da Chap nhan -
          // chuyen ngay sang H48 o ca 2 phia cho dong bo, onConnectionState
          // van giu lam du phong (_startTimer dung ??=, goi lai vo hai).
          _startTimer();
          if (mounted) setState(() => _status = 'In call');
        }
        break;
      case 'ice-candidate':
        if (data != null) {
          final candidate = RTCIceCandidate(
            data['candidate'] as String?,
            data['sdpMid'] as String?,
            data['sdpMLineIndex'] as int?,
          );
          if (_pc != null) {
            await _pc!.addCandidate(candidate);
          } else {
            _pendingCandidates.add(candidate);
          }
        }
        break;
      case 'hangup':
        _hangupFromRemote();
        break;
    }
  }

  void _startTimer() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  void _hangupFromRemote() {
    if (_ended) return;
    _ended = true;
    _cleanup();
    if (mounted) Navigator.of(context).pop();
  }

  /// H48 - nut "Ket thuc": luu lich su voi trang thai da ket noi thanh cong
  /// (CallService.end khong doi lai status, ma status da la ANSWERED tu luc
  /// "Chap nhan" o H47 - xem be/rentbe .../call/CallService.java).
  Future<void> _endCall() async {
    if (_ended) return;
    _ended = true;
    try {
      AppWsClient.instance.send('/app/call.signal', {
        'callId': _callId,
        'toUserId': widget.receiverId,
        'type': 'hangup',
        'data': {},
      });
      if (_callId != null) await CallRepository.end(_callId!, _seconds);
    } catch (_) {
      // Bo qua loi mang - van phai dong man hinh va don dep ket noi WebRTC ben duoi.
    } finally {
      _cleanup();
      if (mounted) Navigator.of(context).pop();
    }
  }

  /// H47 - nut "Tu choi": chua tung "Chap nhan" nen status cuoc goi o BE van
  /// con la MISSED tu luc khoi tao (CallService.initiate) - hien thi mau do
  /// trong lich su cuoc goi dung nhu dac ta.
  ///
  /// Loi 2 - truoc day khong gui tin hieu gi ca, chi dong man hinh cuc bo cua
  /// chinh minh nen dau ben kia (A) khong bao gio biet de quay ve man hinh
  /// truoc. Gio gui "hangup" giong het _endCall() - dau ben kia da co san case
  /// 'hangup' trong _onSignal xu ly dung (_hangupFromRemote()), khong can
  /// them type moi rieng cho "tu choi".
  void _decline() {
    if (_ended) return;
    _ended = true;
    if (_callId != null) {
      AppWsClient.instance.send('/app/call.signal', {
        'callId': _callId,
        'toUserId': widget.receiverId,
        'type': 'hangup',
        'data': {},
      });
    }
    _cleanup();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _toggleSpeaker() async {
    final next = !_speakerOn;
    await Helper.setSpeakerphoneOn(next);
    if (mounted) setState(() => _speakerOn = next);
  }

  void _cleanup() {
    _timer?.cancel();
    _unsubscribe?.call();
    _localStream?.getTracks().forEach((t) => t.stop());
    _pc?.close();
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }

  /// H48 - dinh dang hh:mm:ss neu cuoc goi tu 60 phut tro len, duoi 60 phut
  /// chi hien mm:ss.
  String get _durationLabel {
    final h = _seconds ~/ 3600;
    final m = (_seconds % 3600) ~/ 60;
    final s = _seconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    if (_seconds >= 3600) {
      return '${h.toString().padLeft(2, '0')}:$mm:$ss';
    }
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final connected = _timer != null;
    if (widget.isIncoming && !connected) return _buildIncomingScreen();
    if (connected) return _buildInCallScreen();
    return _buildDialingScreen();
  }

  /// H47 - man hinh nhan cuoc goi.
  Widget _buildIncomingScreen() {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(radius: 56, child: Icon(Icons.person, size: 56)),
            const SizedBox(height: 16),
            Text(
              widget.receiverName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Is calling you',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 64),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    FloatingActionButton(
                      heroTag: 'decline',
                      backgroundColor: Colors.red,
                      onPressed: _decline,
                      child: const Icon(Icons.call_end),
                    ),
                    const SizedBox(height: 8),
                    const Text('Decline', style: TextStyle(color: Colors.white)),
                  ],
                ),
                Column(
                  children: [
                    FloatingActionButton(
                      heroTag: 'answer',
                      backgroundColor: Colors.green,
                      onPressed: _pendingOffer != null ? _answer : null,
                      child: const Icon(Icons.call),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Accept',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Cuoc goi di, chua ket noi (chua co man hinh H.. rieng trong dac ta -
  /// giu giao dien don gian nhu truoc, chi doi ket noi).
  Widget _buildDialingScreen() {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(radius: 56, child: Icon(Icons.person, size: 56)),
            const SizedBox(height: 16),
            Text(
              widget.receiverName,
              style: const TextStyle(color: Colors.white, fontSize: 22),
            ),
            const SizedBox(height: 8),
            Text(_status, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 48),
            FloatingActionButton(
              heroTag: 'cancel',
              backgroundColor: Colors.red,
              onPressed: _endCall,
              child: const Icon(Icons.call_end),
            ),
          ],
        ),
      ),
    );
  }

  /// H48 - man hinh dang trong cuoc goi.
  Widget _buildInCallScreen() {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(radius: 56, child: Icon(Icons.person, size: 56)),
            const SizedBox(height: 16),
            Text(
              widget.receiverName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _durationLabel,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 40),
            IconButton(
              iconSize: 40,
              color: _speakerOn ? Colors.lightBlueAccent : Colors.white,
              icon: Icon(
                _speakerOn ? Icons.volume_up : Icons.volume_up_outlined,
              ),
              onPressed: _toggleSpeaker,
            ),
            const Text('Speaker', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 48),
            FloatingActionButton(
              heroTag: 'end',
              backgroundColor: Colors.red,
              onPressed: _endCall,
              child: const Icon(Icons.call_end),
            ),
            const SizedBox(height: 8),
            const Text('End call', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
