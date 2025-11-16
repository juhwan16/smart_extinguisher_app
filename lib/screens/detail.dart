// lib/screens/detail.dart (최종 병합 및 오류 수정)

import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:smart_extinguisher_app/models/fire_extinguisher.dart';
import 'package:smart_extinguisher_app/utils/http_helper.dart' as http_helper; // ✅ 별칭(prefix) 부여
import 'package:smart_extinguisher_app/login_screen.dart';
import 'package:smart_extinguisher_app/services/bluetooth_service.dart';

class DetailScreen extends StatefulWidget {
  final FireExtinguisher extinguisher;
  const DetailScreen({super.key, required this.extinguisher});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  // --- (친구) 블루투스 변수들 ---
  final MyBluetoothService _ble = MyBluetoothService();
  bool _isScanning = false;
  bool _isConnecting = false;
  final Map<String, fbp.ScanResult> _scanMap = {};
  StreamSubscription<List<fbp.ScanResult>>? _scanSub;

  // --- (본인) 서버 및 UI 변수들 ---
  String? _displayImageUrl;
  bool _isLoading = false; // 서버 업데이트 로딩 상태

  @override
  void initState() {
    super.initState();
    if (widget.extinguisher.imagePath != null && widget.extinguisher.imagePath!.isNotEmpty) {
      // ✅ 수정: http_helper.imageRootUrl (공개 상수) 사용
      _displayImageUrl = '${http_helper.imageRootUrl}${widget.extinguisher.imagePath!}';
    }
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _ble.disconnect();
    super.dispose();
  }

  // --- 서버 업데이트 로직 ---
  Future<void> _updateExtinguisherOnServer() async {
    if (!mounted) return;
    setState(() { _isLoading = true; });

    final body = widget.extinguisher.toJson();
    final extinguisherId = widget.extinguisher.id;

    try {
      // ✅ http_helper의 httpPut 사용
      final response = await http_helper.httpPut('/extinguishers/$extinguisherId', body, context: context);
      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ 서버 저장 완료'), backgroundColor: Colors.green, duration: Duration(seconds: 1)),
        );
      } else if (response.statusCode != 401) {
        final responseBody = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('서버 업데이트 실패: ${responseBody['message'] ?? response.statusCode}')),
        );
      }
    } catch (e) {
      print("업데이트 API 오류: $e");
       if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('네트워크 오류 (업데이트)')),
      );
    } finally {
       if (mounted) {
         setState(() { _isLoading = false; });
       }
    }
  }

  // --- 이미지 선택 및 업로드 로직 ---
  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 1000);

    if (pickedFile != null) {
      if (!mounted) return;
      setState(() { _isLoading = true; });

      // 1. 서버에 이미지 업로드 (MultipartRequest 사용)
      // ✅ 수정: http_helper.imageRootUrl (공개 상수) 사용
      var url = Uri.parse('${http_helper.imageRootUrl}/api/v1/extinguishers/upload/${widget.extinguisher.id}'); 
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      var request = http.MultipartRequest('PUT', url); 

      if (token != null) { request.headers['Authorization'] = 'Bearer $token'; }
      request.files.add(await http.MultipartFile.fromPath('image', pickedFile.path));

      try {
        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);
        
        if (!mounted) return;
        final responseBody = jsonDecode(response.body);

        if (response.statusCode == 200) {
          final newImagePath = responseBody['imagePath'] as String?;
          setState(() {
            widget.extinguisher.imagePath = newImagePath;
            // ✅ 수정: http_helper.imageRootUrl (공개 상수) 사용
            _displayImageUrl = newImagePath != null ? '${http_helper.imageRootUrl}$newImagePath' : null;
          });
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ 이미지가 변경되었습니다.')));
        } else {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('이미지 업로드 실패: ${responseBody['message']}')));
        }
      } catch (e) {
         print("이미지 업로드 오류: $e");
         if (!mounted) return;
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('네트워크 오류')));
      } finally {
         if (mounted) { setState(() { _isLoading = false; }); }
      }
    }
  }

  void _showImageSourceActionSheet() {
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('갤러리에서 선택'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('카메라로 촬영'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      );
  }

  // --- (친구) 블루투스 스캔/연결 로직 ---
  Future<bool> _requestBluetoothPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location, 
    ].request();

    if (statuses[Permission.bluetoothScan] == PermissionStatus.granted &&
        statuses[Permission.bluetoothConnect] == PermissionStatus.granted) {
      return true;
    } else {
      return false;
    }
  }
  
  Future<void> _toggleScan() async {
    print("🤖 [블루투스] _toggleScan 함수 시작");

    if (_isScanning) {
      await _scanSub?.cancel(); _scanSub = null;
      await _ble.stopScan();
      if (mounted) setState(() => _isScanning = false);
      return;
    }
    bool permissionsGranted = await _requestBluetoothPermissions();
    if (!permissionsGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('블루투스 스캔 권한이 필요합니다.'), backgroundColor: Colors.red),
      );
      print("🤖 [블루투스] 권한 거부되어 스캔 중단.");
      return;
    }
    setState(() { _isScanning = true; _scanMap.clear(); });
    _scanSub = _ble.startScan().listen((batch) {
      for (final r in batch) { _scanMap[r.device.remoteId.str] = r; }
      if (mounted) setState(() {});
    }, onError: (_) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('스캔 오류'), backgroundColor: Colors.red),
      );
    }, onDone: () {
      if (mounted) setState(() => _isScanning = false);
    });
  }
  
  Future<void> _connect(fbp.BluetoothDevice device) async {
    if (_isConnecting) return;
    setState(() => _isConnecting = true);
    final res = await _ble.connect(device);
    if (!mounted) return;
    setState(() => _isConnecting = false);
    if (_ble.connectedDevice != null && res.ready) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('블루투스 연결 성공'), backgroundColor: Colors.green),
      );
      setState(() {
        widget.extinguisher.isSoundOn = _ble.soundOn;
        widget.extinguisher.isLightOn = _ble.lightOn;
      });
      _updateExtinguisherOnServer();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.ready ? '연결은 됐지만 제어 특성 없음' : '블루투스 연결 실패'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _disconnect() async {
    await _ble.disconnect();
    if (mounted) setState(() {});
  }

  Widget _scanList() {
    final items = _scanMap.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
    if (items.isEmpty) return const Center(child: Text('표시할 기기 없음'));
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final r = items[i];
        final name = r.advertisementData.advName.isNotEmpty
            ? r.advertisementData.advName
            : (r.device.platformName.isNotEmpty
                ? r.device.platformName
                : 'Unknown');
        return ListTile(
          title: Text(name),
          subtitle: Text(r.device.remoteId.str),
          trailing: Text('${r.rssi} dBm'),
          onTap: () => _connect(r.device),
        );
      },
    );
  }

  // --- 스위치 토글 함수 ---
  Future<void> _toggleSound(bool v) async {
    setState(() { widget.extinguisher.isSoundOn = v; });
    final bleOk = await _ble.toggleSound(v);
    if (!bleOk && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('사운드 전송 실패'), backgroundColor: Colors.red),
      );
      setState(() => widget.extinguisher.isSoundOn = !v);
      return; 
    }
    await _updateExtinguisherOnServer();
  }

  Future<void> _toggleLight(bool v) async {
    setState(() { widget.extinguisher.isLightOn = v; });
    final bleOk = await _ble.toggleLight(v);
    if (!bleOk && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('라이트 전송 실패'), backgroundColor: Colors.red),
      );
      setState(() => widget.extinguisher.isLightOn = !v);
      return; 
    }
    await _updateExtinguisherOnServer();
  }

  // --- build 메소드 ---
  @override
  Widget build(BuildContext context) {
    final connected = _ble.connectedDevice != null;
    final canUseBle = connected && _ble.ready;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.extinguisher.name),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _isLoading ? null : () => Navigator.pop(context, true),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- 이미지 UI ---
            GestureDetector(
              onTap: _isLoading ? null : _showImageSourceActionSheet,
              child: Container(
                height: 250,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey),
                ),
                child: _displayImageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          _displayImageUrl!,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(child: CircularProgressIndicator());
                          },
                          errorBuilder: (context, error, stackTrace) => 
                            const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.broken_image, size: 50, color: Colors.grey),
                                  Text("이미지 로드 실패"),
                                ],
                              ),
                            ),
                        ),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined, size: 50, color: Colors.grey),
                          SizedBox(height: 8),
                          Text("사진을 추가하려면 탭하세요", style: TextStyle(color: Colors.grey)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // --- 블루투스 연결 UI ---
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _toggleScan,
                    icon: Icon(_isScanning ? Icons.stop_circle_outlined : Icons.search),
                    label: Text(_isScanning ? '스캔 중지' : '블루투스 탐색'),
                    style: ElevatedButton.styleFrom(backgroundColor: _isScanning ? Colors.grey : Colors.red, foregroundColor: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: connected && !_isConnecting ? _disconnect : null,
                    icon: const Icon(Icons.power_settings_new),
                    label: const Text('연결 해제'),
                    style: ElevatedButton.styleFrom(backgroundColor: connected ? Colors.red : Colors.grey, foregroundColor: Colors.white),
                  ),
                ),
              ],
            ),
            if (_isConnecting)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 12),
            if (_isScanning || _scanMap.isNotEmpty)
              SizedBox( // 스캔 목록 높이 제한
                height: 200, 
                child: Card(
                  elevation: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Text("주변 기기", style: Theme.of(context).textTheme.titleMedium),
                      ),
                      const Divider(height: 1),
                      Expanded(child: _scanList()),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // --- 스위치 UI ---
            SwitchListTile(
              title: const Text('🔊 Sound', style: TextStyle(fontSize: 18)),
              value: widget.extinguisher.isSoundOn,
              onChanged: _isLoading || !canUseBle ? null : _toggleSound,
              activeColor: Colors.red,
            ),
            SwitchListTile(
              title: const Text('💡 Light', style: TextStyle(fontSize: 18)),
              value: widget.extinguisher.isLightOn,
              onChanged: _isLoading || !canUseBle ? null : _toggleLight, 
              activeColor: Colors.red,
            ),
            
            if (_isLoading) ...[
              const SizedBox(height: 20),
              const Center(child: CircularProgressIndicator()),
            ]
          ],
        ),
      ),
    );
  }
}