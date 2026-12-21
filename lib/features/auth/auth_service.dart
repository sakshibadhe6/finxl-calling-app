import 'dart:convert';

import 'package:http/http.dart' as http;

import 'user_role.dart';

class AuthService {
  static const String baseUrl = 'http://localhost:3001/api';

    // TEMPORARY: set to false once the real backend (port 3001) is running
  static const bool useMockLogin = false;

  static UserRole currentRole = UserRole.student;
  static String? token;
  static String? userName;

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
        if (useMockLogin) {
      // Role is guessed from the email, e.g. admin@finxl.com -> admin
      final prefix = email.trim().toLowerCase().split('@').first;
      const roles = ['admin', 'operations', 'trainer', 'placement', 'student'];
      final role = roles.contains(prefix) ? prefix : 'student';

      token = 'mock-token';
      userName = 'Test ${role[0].toUpperCase()}${role.substring(1)}';

      switch (role) {
        case 'admin':
          currentRole = UserRole.admin;
          break;
        case 'operations':
          currentRole = UserRole.operations;
          break;
        case 'trainer':
          currentRole = UserRole.trainer;
          break;
        case 'placement':
          currentRole = UserRole.placement;
          break;
        default:
          currentRole = UserRole.student;
      }

      return {
        'id': 1,
        'name': userName,
        'email': email.trim(),
        'role': role,
      };
    }

    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Invalid email or password');
    }

    final data = jsonDecode(response.body);

    if (data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Login failed',
      );
    }

    token = data['token'];

    final user = data['user'];

    userName = user['name'];

    final role =
        (user['role'] ?? '')
            .toString()
            .toLowerCase();

    switch (role) {
      case 'admin':
        currentRole = UserRole.admin;
        break;

      case 'operations':
        currentRole = UserRole.operations;
        break;

      case 'trainer':
        currentRole = UserRole.trainer;
        break;

      case 'placement':
        currentRole = UserRole.placement;
        break;

      default:
        currentRole = UserRole.student;
    }

    return user;
  }

  static Map<String, String> get authHeaders => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  static void logout() {
    token = null;
    userName = null;
    currentRole = UserRole.student;
  }
}