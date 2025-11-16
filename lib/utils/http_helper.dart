// lib/utils/http_helper.dart
//
// AWS Lambda Function URL + x-api-key 기반 HTTP 헬퍼
// - baseUrl: Lambda Function URL
// - apiKey : Lambda에 설정한 API_KEY
// - Authorization: Bearer <auth_token>
// - 401 응답 시 자동 로그아웃 처리

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:smart_extinguisher_app/login_screen.dart';

// ✅ 1. AWS Lambda Function URL
const String baseUrl =
    'https://fxrw4kkpbgieegs6kcnhwme6je0evxay.lambda-url.ap-northeast-2.on.aws';

// ✅ 2. 이미지용 루트 URL (현재 AWS에 이미지 서버는 없지만,
//    detail.dart 등에서 참조하므로 일단 baseUrl와 동일하게 둔다.
//    추후 S3/CloudFront 사용 시 이 값만 교체하면 된다.)
const String imageRootUrl = baseUrl;

// ✅ 3. Lambda에 설정한 API_KEY (콘솔에서 설정한 값으로 맞춰야 함)
const String apiKey = '123'; // 필요하면 실제 값으로 변경

// ---------------------- 공통 유틸 ----------------------

Future<String?> _getToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('auth_token');
}

// 401 발생 시 토큰 삭제 후 로그인 화면으로 이동
Future<void> _handleUnauthorized(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('auth_token');

  if (!context.mounted) return;

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (_) => false,
  );

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('세션이 만료되었습니다. 다시 로그인해주세요.'),
    ),
  );
}

// ---------------------- HTTP 메서드들 ----------------------

// GET
Future<http.Response> httpGet(
  String endpoint, {
  BuildContext? context,
}) async {
  final token = await _getToken();
  final url = Uri.parse('$baseUrl$endpoint');

  final headers = <String, String>{
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  final response = await http.get(url, headers: headers);

  if (response.statusCode == 401 && context != null) {
    await _handleUnauthorized(context);
  }

  return response;
}

// POST
Future<http.Response> httpPost(
  String endpoint,
  Map<String, dynamic> body, {
  BuildContext? context,
}) async {
  final token = await _getToken();
  final url = Uri.parse('$baseUrl$endpoint');

  final headers = <String, String>{
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  final response = await http.post(
    url,
    headers: headers,
    body: jsonEncode(body),
  );

  if (response.statusCode == 401 && context != null) {
    await _handleUnauthorized(context);
  }

  return response;
}

// PUT (추후 소화기 상태 업데이트 등에 사용 예정)
Future<http.Response> httpPut(
  String endpoint,
  Map<String, dynamic> body, {
  BuildContext? context,
}) async {
  final token = await _getToken();
  final url = Uri.parse('$baseUrl$endpoint');

  final headers = <String, String>{
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  final response = await http.put(
    url,
    headers: headers,
    body: jsonEncode(body),
  );

  if (response.statusCode == 401 && context != null) {
    await _handleUnauthorized(context);
  }

  return response;
}

// DELETE (추후 소화기 삭제 등에 사용 예정)
Future<http.Response> httpDelete(
  String endpoint, {
  BuildContext? context,
}) async {
  final token = await _getToken();
  final url = Uri.parse('$baseUrl$endpoint');

  final headers = <String, String>{
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  final response = await http.delete(url, headers: headers);

  if (response.statusCode == 401 && context != null) {
    await _handleUnauthorized(context);
  }

  return response;
}
