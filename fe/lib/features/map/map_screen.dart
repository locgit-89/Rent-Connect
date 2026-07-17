import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/route_observer.dart';
import '../../models/map_marker.dart';
import '../../models/room.dart';
import '../../shared/utils/app_notice.dart';
import '../../state/ai_search_repository.dart';
import '../../state/auth_provider.dart';
import '../../state/map_repository.dart';
import '../../state/room_repository.dart';
import '../../state/unread_messages_provider.dart';
import '../auth/home_screen.dart';
import '../auth/register_screen.dart';
import '../calling/calls_history_screen.dart';
import '../favorites/favorites_screen.dart';
import '../favorites/history_screen.dart';
import '../messaging/messages_inbox_screen.dart';
import 'address_rooms_sheet.dart';
import 'empty_state_screen.dart';
import 'filter_sheet.dart';

/// H1 (mac dinh, guest/tenant) / H1E (sau khi bat dinh vi) / H10 (khi da dang nhap, co them search AI + nut Home).
/// H19 - neu truyen focusRoom (tu H15/H16 bam Dinh vi) se can giua vao phong do va gan ghim do.
class MapScreen extends ConsumerStatefulWidget {
  final Room? focusRoom;

  /// Yeu cau 7 (2026-07-15), sua lai boi Nang cap 1 (2026-07-16) - chi co y
  /// nghia khi focusRoom != null: true neu khach dang xem (nguoi bam nut
  /// dinh vi o H16 "Da o") HIEN DANG thue phong nay (hop dong ACTIVE) ->
  /// icon nha mau vang chuoi (giong mau "dang cho thue" tren ban do thuong);
  /// false -> khach DA TUNG o phong nay nhung hop dong da ket thuc -> icon
  /// mau DEN (khong con mau do nhu truoc).
  final bool focusActive;

  const MapScreen({super.key, this.focusRoom, this.focusActive = false});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> with RouteAware {
  final MapController _mapController = MapController();

  late LatLng _center = widget.focusRoom != null
      ? LatLng(widget.focusRoom!.latitude, widget.focusRoom!.longitude)
      : const LatLng(
          AppConstants.defaultCenterLat,
          AppConstants.defaultCenterLng,
        );
  LatLng? _userLocation;

  /// Yeu cau 2 - "ghim" vi tri tren ban do: _pinning=true trong luc dang
  /// chon vi tri (icon ghim noi giua man hinh, chua chot), _pinnedLocation
  /// khac null sau khi da chot ("bam nut Ghim") - luc do no thay the
  /// _center lam tam tim kiem, giong co che _userLocation nhung nguoi dung
  /// tu chon vi tri thay vi lay GPS.
  bool _pinning = false;
  LatLng? _pinnedLocation;

  double _radiusKm = AppConstants.defaultRadiusKm;
  RangeValues _priceRange = RangeValues(
    0,
    AppConstants.maxFilterPriceVnd.toDouble(),
  );
  bool _wifi = false;
  bool _kitchen = false;
  bool _balcony = false;

  List<MapMarker> _markers = [];
  bool _loading = false;
  int _navIndex = 0;

  /// Yeu cau 1 (H10) - addressId duoc AI search tim thay gan nhat, hien thi
  /// icon mau xanh tren ban do cho den lan tim kiem tiep theo.
  int? _highlightedAddressId;

  @override
  void initState() {
    super.initState();
    _loadMarkers();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  /// Loi 2/3 - man hinh nay dang duoc quay lai tu 1 route khac (vd chu nha
  /// vua them phong o luong rieng roi pop ve day) - tai lai de hien du lieu
  /// moi nhat thay vi giu danh sach phong cu.
  @override
  void didPopNext() {
    _loadMarkers();
  }

  Future<void> _loadMarkers() async {
    setState(() => _loading = true);
    try {
      final markers = await MapRepository.markers(
        RoomFilter(
          lat: _center.latitude,
          lng: _center.longitude,
          radiusKm: _radiusKm,
          minPrice: _priceRange.start,
          maxPrice: _priceRange.end,
          wifi: _wifi ? true : null,
          kitchen: _kitchen ? true : null,
          balcony: _balcony ? true : null,
        ),
      );
      if (mounted) setState(() => _markers = markers);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleLocation() async {
    if (_userLocation != null) {
      setState(() {
        _userLocation = null;
        _center = const LatLng(
          AppConstants.defaultCenterLat,
          AppConstants.defaultCenterLng,
        );
      });
      _mapController.move(_center, _mapController.camera.zoom);
      _loadMarkers();
      return;
    }

    // Yeu cau 2 - GPS va ghim thu cong la 2 nguon tam ban do doc lap nhau,
    // bat GPS thi huy ghim dang co de tranh 2 trang thai "tam ban do" cung
    // ton tai mot luc gay nham lan.
    if (_pinnedLocation != null || _pinning) {
      setState(() {
        _pinnedLocation = null;
        _pinning = false;
      });
    }

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied) {
      await Geolocator.openAppSettings();
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    setState(() {
      _userLocation = LatLng(position.latitude, position.longitude);
      _center = _userLocation!;
    });
    _mapController.move(_center, _mapController.camera.zoom);
    _loadMarkers();
  }

  /// Yeu cau 2 - nut icon "ghim" canh nut dinh vi: bam lan 1 vao trang thai
  /// dang chon vi tri (icon ghim noi giua man hinh), bam lan nua khi da chot
  /// ghim se bo ghim va quay ve vi tri mac dinh. Bam khi dang chon (chua
  /// chot) se huy buoc chon do.
  void _togglePin() {
    if (_pinnedLocation != null) {
      setState(() {
        _pinnedLocation = null;
        _pinning = false;
        _center = const LatLng(
          AppConstants.defaultCenterLat,
          AppConstants.defaultCenterLng,
        );
      });
      _mapController.move(_center, _mapController.camera.zoom);
      _loadMarkers();
      return;
    }
    if (_pinning) {
      setState(() => _pinning = false);
      return;
    }
    if (_userLocation != null) {
      setState(() => _userLocation = null);
    }
    setState(() => _pinning = true);
  }

  /// Yeu cau 2 - nut "Ghim" duoi icon ghim noi giua man hinh: chot vi tri
  /// dang la tam ban do hien tai lam tam tim kiem moi (thay _center), vong
  /// tron ban kinh va marker ghim se tu ve lai theo _center/_pinnedLocation.
  void _confirmPin() {
    final pinned = _mapController.camera.center;
    setState(() {
      _pinnedLocation = pinned;
      _pinning = false;
      _center = pinned;
    });
    _loadMarkers();
  }

  Future<void> _openFilter() async {
    final result = await showModalBottomSheet<FilterResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterSheet(
        initial: FilterResult(
          priceRange: _priceRange,
          distanceRange: RangeValues(0, _radiusKm),
          wifi: _wifi,
          kitchen: _kitchen,
          balcony: _balcony,
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      _priceRange = result.priceRange;
      _radiusKm = result.distanceRange.end;
      _wifi = result.wifi;
      _kitchen = result.kitchen;
      _balcony = result.balcony;
    });
    _loadMarkers();
  }

  /// Yeu cau 3 - man hinh moi H1F: pop-up voi 1 o nhap rong, nut Huy (trai) va
  /// nut Tim. Neu AI tim thay phong phu hop: dong pop-up, highlight icon mau
  /// xanh + can giua ban do vao phong do (giong logic cu). Neu khong tim
  /// duoc: AI tra loi ngay trong o nhap, pop-up van mo, nguoi dung tu bam Huy
  /// de thoat.
  Future<void> _openAiSearchDialog() async {
    final controller = TextEditingController();
    bool loading = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> doSearch() async {
            final query = controller.text.trim();
            if (query.isEmpty) return;
            setDialogState(() => loading = true);
            try {
              final result = await AiSearchRepository.search(
                query: query,
                lat: _center.latitude,
                lng: _center.longitude,
                radiusKm: _radiusKm,
              );
              final room = result.room;
              if (room == null) {
                setDialogState(() {
                  loading = false;
                  controller.text =
                      result.message ??
                      'No rooms found matching your request.';
                });
                return;
              }
              final marker = MapMarker.fromRoom(
                addressId: room.addressId,
                addressLabel: room.addressLabel,
                address: room.address,
                latitude: room.latitude,
                longitude: room.longitude,
              );
              if (mounted) {
                setState(() {
                  _highlightedAddressId = room.addressId;
                  if (!_markers.any((m) => m.addressId == room.addressId)) {
                    _markers = [..._markers, marker];
                  }
                  _center = LatLng(room.latitude, room.longitude);
                });
                _mapController.move(_center, 16);
              }
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              if (result.nearby && mounted) {
                showAppNotice(context, result.message ?? '');
              }
            } on ApiException catch (e) {
              setDialogState(() {
                loading = false;
                controller.text = e.message;
              });
            } catch (_) {
              setDialogState(() {
                loading = false;
                controller.text = 'Could not search right now, please try again later.';
              });
            }
          }

          return AlertDialog(
            title: const Text('AI search'),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              enabled: !loading,
              decoration: const InputDecoration(
                hintText: 'Enter an address or describe the room you want...',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: loading ? null : doSearch,
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Search'),
              ),
            ],
          );
        },
      ),
    );
  }

  bool get _isLoggedIn => ref.watch(authControllerProvider) is AuthLoggedIn;

  int _messagesEpoch = 0;
  int _callsEpoch = 0;

  void _onNavTap(int index) {
    setState(() {
      _navIndex = index;
      // Buoc IndexedStack remount (initState/_load lai) dung luc chuyen den
      // tab nay, tranh hien du lieu cu da nap tu lan dau mount (Loi 1).
      if (index == 3) _messagesEpoch++;
      if (index == 4) _callsEpoch++;
    });
  }

  /// Yeu thich/Da o/Tin nhan/Cuoc goi: cung mot thanh dieu huong duoi voi tab
  /// Ban do (xem wireframe H15/H16/H18/H22) - chuyen tab tai cho bang
  /// IndexedStack, khong push route moi (tranh lam thanh dieu huong bien mat
  /// va phai bam back de quay lai).
  Widget _buildAuxTab(int index) {
    if (!_isLoggedIn) {
      const titles = ['Favorites', 'History', 'Messages', 'Calls'];
      const messages = [
        'Your favorites list is empty.',
        'Your rental history is empty.',
        'No messages yet.',
        'No calls yet.',
      ];
      return EmptyStateScreen(
        title: titles[index - 1],
        message: messages[index - 1],
      );
    }
    return switch (index) {
      1 => const FavoritesScreen(),
      2 => const HistoryScreen(),
      3 => MessagesInboxScreen(key: ValueKey('messages-$_messagesEpoch')),
      _ => CallsHistoryScreen(key: ValueKey('calls-$_callsEpoch')),
    };
  }

  /// Yeu cau 1+2 - bam vao 1 icon (du 1 hay nhieu phong) luon mo H1G truoc,
  /// khong con mo thang H2 nhu cu.
  void _openAddress(MapMarker marker) {
    AddressRoomsSheet.show(context, marker.addressId);
  }

  /// Yeu cau 5+6 (2026-07-15) - mau icon tren ban do theo trang thai phong +
  /// quan he voi nguoi xem, xem MapService.colorFor() o backend (nguon su
  /// that nam o server, FE chi map ten mau sang Color).
  /// Sua 2026-07-16 - bang mau moi: tim (phong trong cua chinh minh) uu tien
  /// hon vang chuoi (dang cho thue/cho xac nhan - gio dung chung 1 mau);
  /// phong cua nguoi khac mau do. Mau xanh (ket qua AI search) van la lop
  /// highlight rieng, xu ly truoc khi goi ham nay (xem noi goi ben duoi).
  static const Color _bananaYellow = Color(0xFFFFE135);

  Color _markerColor(String color) {
    return switch (color) {
      'purple' => Colors.purple,
      'yellow' => _bananaYellow,
      _ => Colors.red,
    };
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = ref.watch(unreadMessagesProvider);
    final missedCalls = ref.watch(missedCallsProvider);
    return Scaffold(
      body: IndexedStack(
        index: _navIndex,
        children: [
          _buildMapTab(),
          _buildAuxTab(1),
          _buildAuxTab(2),
          _buildAuxTab(3),
          _buildAuxTab(4),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: _onNavTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Map'),
          const BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Favorites',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_work),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('$unreadCount'),
              isLabelVisible: unreadCount > 0,
              backgroundColor: Colors.red,
              child: const Icon(Icons.message),
            ),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('$missedCalls'),
              isLabelVisible: missedCalls > 0,
              backgroundColor: Colors.red,
              child: const Icon(Icons.call),
            ),
            label: 'Calls',
          ),
        ],
      ),
    );
  }

  Widget _buildMapTab() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(initialCenter: _center, initialZoom: 14),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.g4.rentbe.rentfull',
            ),
            CircleLayer(
              circles: [
                CircleMarker(
                  point: _center,
                  radius: _radiusKm * 1000,
                  useRadiusInMeter: true,
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderColor: AppColors.primary.withValues(alpha: 0.5),
                  borderStrokeWidth: 1,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                if (_userLocation != null)
                  Marker(
                    point: _userLocation!,
                    width: 24,
                    height: 24,
                    child: const Icon(
                      Icons.circle,
                      color: Colors.red,
                      size: 20,
                    ),
                  ),
                // Yeu cau 2 - ghim da chot: gan co dinh tren ban do tai vi
                // tri dia ly do (khac icon ghim noi giua man hinh luc dang
                // chon, icon nay di theo toa do that nen van dung yen khi
                // pan ban do sau khi chot).
                if (_pinnedLocation != null)
                  Marker(
                    point: _pinnedLocation!,
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.push_pin,
                      color: AppColors.primary,
                      size: 34,
                    ),
                  ),
                // Yeu cau 7 (2026-07-15) - icon nha (khong con la icon dinh vi
                // chung chung nhu truoc). Nang cap 1 (2026-07-16) - mau vang
                // chuoi neu khach van dang thue, mau DEN neu da tung o
                // (hop dong ket thuc) thay vi mau do nhu truoc.
                if (widget.focusRoom != null)
                  Marker(
                    point: LatLng(
                      widget.focusRoom!.latitude,
                      widget.focusRoom!.longitude,
                    ),
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.home,
                      color: widget.focusActive ? _bananaYellow : Colors.black,
                      size: 40,
                    ),
                  ),
                // Dieu chinh 2026-07-13 - icon khong bao gio hien gia nua,
                // du dia chi chi co dung 1 phong; gia chi thay duoc sau khi
                // bam icon mo danh sach phong (H1G).
                ..._markers.map(
                  (m) => Marker(
                    point: LatLng(m.latitude, m.longitude),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _openAddress(m),
                      child: Icon(
                        Icons.home,
                        color: m.addressId == _highlightedAddressId
                            ? Colors.green
                            : _markerColor(m.color),
                        size: 32,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (_loading)
          const Positioned(
            top: 8,
            right: 8,
            child: CircularProgressIndicator(),
          ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                if (_isLoggedIn)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                      ),
                      onPressed: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const HomeScreen(),
                            ),
                          );
                        }
                      },
                      child: const Text('Home'),
                    ),
                  )
                else
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    ),
                    child: const Text('Sign up'),
                  ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _openFilter,
                  child: const Text('Filter'),
                ),
              ],
            ),
          ),
        ),
        // Yeu cau (di chuyen nut tim kiem) - dat ngay phia tren nut "Bat dinh
        // vi" thay vi tren thanh SafeArea o dau man hinh.
        Positioned(
          right: 12,
          bottom: 158,
          child: FloatingActionButton(
            heroTag: 'ai-search',
            onPressed: _openAiSearchDialog,
            child: const Icon(Icons.search),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 90,
          child: FloatingActionButton(
            heroTag: 'locate',
            onPressed: _toggleLocation,
            backgroundColor: _userLocation != null ? AppColors.danger : null,
            child: Icon(
              _userLocation != null ? Icons.location_off : Icons.my_location,
            ),
          ),
        ),
        // Yeu cau 2 - icon "ghim" canh nut dinh vi, cho phep nguoi dung tu
        // chon 1 diem bat ky lam tam tim kiem thay vi chi dung GPS/mac dinh.
        // Yeu cau 7 - an nut nay khi ban do dang o che do xem 1 phong cu the
        // (mo tu nut dinh vi trong "Da o"/yeu thich): luc do khong can chon
        // tam tim kiem, chi can xem dung vi tri phong.
        if (widget.focusRoom == null)
          Positioned(
            right: 78,
            bottom: 90,
            child: FloatingActionButton(
              heroTag: 'pin',
              onPressed: _togglePin,
              backgroundColor: (_pinnedLocation != null || _pinning)
                  ? AppColors.danger
                  : null,
              child: Icon(
                _pinnedLocation != null ? Icons.push_pin : Icons.push_pin_outlined,
              ),
            ),
          ),
        // Yeu cau 2 - dang chon vi tri ghim: icon ghim noi co dinh giua man
        // hinh (khong gan LatLng nao ca, chi la overlay tren Stack nen se
        // dung yen tai chinh giua man hinh trong khi ban do pan ben duoi),
        // kem nut "Ghim" ben duoi de chot vi tri dang la tam ban do.
        if (_pinning)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.push_pin,
                  color: AppColors.primary,
                  size: 40,
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _confirmPin,
                  child: const Text('Pin'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
