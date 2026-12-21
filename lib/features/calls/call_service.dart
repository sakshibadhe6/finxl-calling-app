import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_service.dart';

/// One call row from the backend.
class CallRecord {
  final int id;
  final int? studentId;
  final String name;
  final String? phone;
  final String type; // Student, Trainer...
  final String direction; // outgoing | incoming
  final String status; // completed | missed | pending
  final DateTime startedAt;
  final int durationSeconds;
  final String? recordingUrl;
  final String? notes;

  CallRecord({
    required this.id,
    this.studentId,
    required this.name,
    required this.phone,
    required this.type,
    required this.direction,
    required this.status,
    required this.startedAt,
    required this.durationSeconds,
    required this.recordingUrl,
    required this.notes,
  });

  factory CallRecord.fromJson(Map<String, dynamic> j) => CallRecord(
        id: j['id'],
        studentId: j['studentId'],
        name: j['name'] ?? '',
        phone: j['phone'],
        type: j['type'] ?? 'Student',
        direction: j['direction'] ?? 'outgoing',
        status: j['status'] ?? 'pending',
        startedAt: DateTime.tryParse(j['startedAt'] ?? '')?.toLocal() ??
            DateTime.now(),
        durationSeconds: j['durationSeconds'] ?? 0,
        recordingUrl: j['recordingUrl'],
        notes: j['notes'],
      );

  /// "4m 05s" style text for tables.
  String get durationText {
    if (durationSeconds <= 0) return '-';
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return m > 0 ? '${m}m ${s.toString().padLeft(2, '0')}s' : '${s}s';
  }
}

class CallStats {
  final int total, completed, missed, pending;
  CallStats(this.total, this.completed, this.missed, this.pending);
}

/// One student from the backend.
class StudentRecord {
  final int id;
  final String name;
  final String phone; // stored like +919876543210
  final String course;
  final String status; // Available | Busy
  final int callCount;

  StudentRecord({
    required this.id,
    required this.name,
    required this.phone,
    required this.course,
    required this.status,
    required this.callCount,
  });

  factory StudentRecord.fromJson(Map<String, dynamic> j) => StudentRecord(
        id: j['id'],
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        course: j['course'] ?? '',
        status: j['status'] ?? 'Available',
        callCount: j['callCount'] ?? 0,
      );

  /// "+91 9876543210" for display.
  String get phoneDisplay {
    if (phone.startsWith('+91') && phone.length == 13) {
      return '+91 ${phone.substring(3)}';
    }
    return phone;
  }
}

/// Talks to the FinXL backend. Uses the login token from AuthService.
class CallService {
  static String get _base => AuthService.baseUrl; // http://localhost:3001/api

  static Map<String, dynamic> _decode(http.Response r) {
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode >= 400 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Something went wrong');
    }
    return data;
  }

  // ------------------------------------------------------------------
  // Calls
  // ------------------------------------------------------------------

  /// Numbers for the 4 dashboard cards.
  static Future<CallStats> fetchStats() async {
    final r = await http.get(Uri.parse('$_base/calls/stats'),
        headers: AuthService.authHeaders);
    final s = _decode(r)['stats'];
    return CallStats(s['total'], s['completed'], s['missed'], s['pending']);
  }

  /// Recent calls. Filters are optional: status, type, search, from, to (yyyy-MM-dd).
  static Future<List<CallRecord>> fetchCalls({
    int limit = 50,
    String? status,
    String? type,
    String? search,
    String? from,
    String? to,
    int? studentId,
    bool hasRecording = false,
  }) async {
    final query = <String, String>{
      'limit': '$limit',
      if (status != null) 'status': status,
      if (type != null) 'type': type,
      if (search != null && search.isNotEmpty) 'search': search,
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (studentId != null) 'studentId': '$studentId',
      if (hasRecording) 'hasRecording': '1',
    };
    final uri = Uri.parse('$_base/calls').replace(queryParameters: query);
    final r = await http.get(uri, headers: AuthService.authHeaders);
    final list = _decode(r)['calls'] as List;
    return list.map((e) => CallRecord.fromJson(e)).toList();
  }

  /// The logged-in user's saved phone number (Exotel rings this first).
  static Future<String?> fetchMyPhone() async {
    final r = await http.get(Uri.parse('$_base/me'),
        headers: AuthService.authHeaders);
    return _decode(r)['user']['phone'];
  }

  static Future<void> saveMyPhone(String phone) async {
    final r = await http.patch(Uri.parse('$_base/me'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'phone': phone}));
    _decode(r);
  }

  /// 'live' when real Exotel is connected, 'test' when calls are simulated.
  static Future<String> fetchMode() async {
    final r = await http.get(Uri.parse('$_base/exotel/status'),
        headers: AuthService.authHeaders);
    return _decode(r)['mode'];
  }

  /// Click-to-call: Exotel rings YOUR phone first, then connects the student.
  /// Returns the new call (status will be "pending" until the call ends).
  static Future<CallRecord> startCall({
    required String studentPhone,
    required String studentName,
    int? studentId,
    String type = 'Student',
    String? notes,
  }) async {
    final r = await http.post(Uri.parse('$_base/exotel/call'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'to': studentPhone,
          'contactName': studentName,
          'contactType': type,
          if (studentId != null) 'studentId': studentId,
          if (notes != null) 'notes': notes,
        }));
    return CallRecord.fromJson(_decode(r)['call']);
  }

  /// Ask the backend to re-check a call with Exotel (if the result never arrived).
  static Future<CallRecord> refreshCall(int id) async {
    final r = await http.post(Uri.parse('$_base/exotel/sync/$id'),
        headers: AuthService.authHeaders);
    return CallRecord.fromJson(_decode(r)['call']);
  }

  // ------------------------------------------------------------------
  // Students
  // ------------------------------------------------------------------

  static Future<List<StudentRecord>> fetchStudents({String? search}) async {
    final uri = Uri.parse('$_base/students').replace(
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final r = await http.get(uri, headers: AuthService.authHeaders);
    final list = _decode(r)['students'] as List;
    return list.map((e) => StudentRecord.fromJson(e)).toList();
  }

  static Future<StudentRecord> addStudent({
    required String name,
    required String phone,
    String course = '',
    String status = 'Available',
  }) async {
    final r = await http.post(Uri.parse('$_base/students'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'name': name,
          'phone': phone,
          'course': course,
          'status': status,
        }));
    return StudentRecord.fromJson(_decode(r)['student']);
  }

  static Future<StudentRecord> updateStudent(
    int id, {
    required String name,
    required String phone,
    String course = '',
    String status = 'Available',
  }) async {
    final r = await http.patch(Uri.parse('$_base/students/$id'),
        headers: AuthService.authHeaders,
        body: jsonEncode({
          'name': name,
          'phone': phone,
          'course': course,
          'status': status,
        }));
    return StudentRecord.fromJson(_decode(r)['student']);
  }

  static Future<void> deleteStudent(int id) async {
    final r = await http.delete(Uri.parse('$_base/students/$id'),
        headers: AuthService.authHeaders);
    _decode(r);
  }
}