// lib/screens/list.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:smart_extinguisher_app/models/fire_extinguisher.dart';
import 'package:smart_extinguisher_app/screens/detail.dart'; // DetailScreen
import 'package:smart_extinguisher_app/utils/http_helper.dart';

class FireExtinguisherListScreen extends StatefulWidget {
  const FireExtinguisherListScreen({super.key});

  @override
  State<FireExtinguisherListScreen> createState() =>
      _FireExtinguisherListScreenState();
}

class _FireExtinguisherListScreenState
    extends State<FireExtinguisherListScreen> {
  bool _loading = false;
  List<FireExtinguisher> _items = [];

  @override
  void initState() {
    super.initState();
    _loadExtinguishers();
  }

  Future<void> _loadExtinguishers() async {
    setState(() => _loading = true);
    try {
      // AWS: GET /api/v1/extinguishers
      final res = await httpGet('/api/v1/extinguishers', context: context);
      final data = jsonDecode(res.body);

      if (res.statusCode == 200 && data['ok'] == true) {
        final List raw = data['items'] ?? [];

        _items = raw.map((e) {
          return FireExtinguisher(
            id: e['id'] ?? '',
            name: e['name'] ?? '',
            imagePath: e['imagePath'],
            isSoundOn: e['isSoundOn'] ?? false,
            isLightOn: e['isLightOn'] ?? false,
          );
        }).toList();

        setState(() {});
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '목록 불러오기 실패: ${data['detail'] ?? data['error'] ?? "알 수 없는 오류"}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('오류 발생: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        centerTitle: true,
        title: const Text(
          '소화기 목록',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black54),
            onPressed: _loadExtinguishers,
            tooltip: '새로고침',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? Center(
                    child: Text(
                      '등록된 소화기가 없습니다.',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    itemCount: _items.length,
                    itemBuilder: (_, index) {
                      final ex = _items[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              // 🔴 여기가 핵심: DetailScreen 사용
                              builder: (_) => DetailScreen(extinguisher: ex),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // 이미지 영역
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    bottomLeft: Radius.circular(20),
                                  ),
                                ),
                                child: ex.imagePath == null
                                    ? Icon(
                                        Icons.fire_extinguisher_outlined,
                                        size: 42,
                                        color: Colors.grey[500],
                                      )
                                    : Image.network(
                                        '$imageRootUrl${ex.imagePath}',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Icon(
                                          Icons.broken_image,
                                          color: Colors.grey[500],
                                          size: 40,
                                        ),
                                      ),
                              ),

                              // 텍스트 영역
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ex.name,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.volume_up,
                                            size: 18,
                                            color: ex.isSoundOn
                                                ? Colors.green
                                                : Colors.redAccent,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            ex.isSoundOn
                                                ? '경보음 켜짐'
                                                : '경보음 꺼짐',
                                            style: TextStyle(
                                              color: ex.isSoundOn
                                                  ? Colors.green
                                                  : Colors.redAccent,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const Padding(
                                padding: EdgeInsets.only(right: 12.0),
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.grey,
                                  size: 28,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
