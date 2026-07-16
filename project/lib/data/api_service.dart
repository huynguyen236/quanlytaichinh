import 'dart:convert'; // chuyển đổi JSON <-> Dart object
import 'dart:io' show Platform; // nhận biết đang chạy trên nền tảng nào
import 'package:flutter/foundation.dart' show kIsWeb; // nhận biết web
import 'package:http/http.dart' as http; // thư viện gọi HTTP

/// Địa chỉ server ASP.NET Core — tự chọn theo nền tảng:
/// - Android emulator: 10.0.2.2 là địa chỉ đặc biệt trỏ về máy host
/// - Desktop/Web/iOS simulator: localhost
/// - Thiết bị THẬT (điện thoại cắm dây/Wi-Fi): vẫn phải đổi thành IP LAN
///   của máy tính (vd: 192.168.1.5), vì 10.0.2.2 chỉ có trên emulator.
final String baseUrl =
    !kIsWeb && Platform.isAndroid
        ? 'http://10.0.2.2:5000/api'
        : 'http://localhost:5000/api';

/// Lớp này chứa tất cả các hàm gọi API lên server.
/// Mỗi hàm tương ứng 1 endpoint trên ASP.NET Core.
class ApiService {
  // ─────────────────────────────────────────
  // Phần AUTH (đăng nhập / đăng ký)
  // ─────────────────────────────────────────

  /// Gọi POST /api/auth/login
  /// Trả về: { token, user: { id, name, email } }
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    // Tạo URL từ baseUrl + đường dẫn endpoint
    final url = Uri.parse('$baseUrl/auth/login');

    // Gửi request POST lên server
    final response = await http.post(
      url,
      // Báo cho server biết mình gửi JSON
      headers: {'Content-Type': 'application/json'},
      // Chuyển Map Dart thành chuỗi JSON để gửi lên
      body: jsonEncode({'email': email, 'password': password}),
    );

    // Kiểm tra server trả về thành công (status 200)
    if (response.statusCode == 200) {
      // Chuyển chuỗi JSON nhận được thành Map Dart
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      // Ném lỗi nếu server báo thất bại
      throw Exception('Đăng nhập thất bại: ${response.statusCode}');
    }
  }

  /// Gọi POST /api/auth/register
  /// Trả về: { token, user: { id, name, email } }
  static Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    final url = Uri.parse('$baseUrl/auth/register');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Đăng ký thất bại: ${response.statusCode}');
    }
  }

  // ─────────────────────────────────────────
  // Phần GROUP (nhóm quỹ)
  // ─────────────────────────────────────────

  /// Gọi GET /api/groups/current
  /// Trả về toàn bộ thông tin nhóm hiện tại của user
  static Future<Map<String, dynamic>> getCurrentGroup(String token) async {
    final url = Uri.parse('$baseUrl/groups/current');

    final response = await http.get(
      url,
      // Gửi kèm token để server biết user là ai
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Không lấy được nhóm: ${response.statusCode}');
    }
  }

  /// Gọi POST /api/groups
  /// Tạo nhóm mới, trả về nhóm vừa tạo
  static Future<Map<String, dynamic>> createGroup(
    String token,
    String name,
    int initialBalance,
  ) async {
    final url = Uri.parse('$baseUrl/groups');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'name': name, 'initialBalance': initialBalance}),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Tạo nhóm thất bại: ${response.statusCode}');
    }
  }

  /// Gọi POST /api/groups/join
  /// Tham gia nhóm bằng mã mời
  static Future<Map<String, dynamic>> joinByCode(
    String token,
    String code,
  ) async {
    final url = Uri.parse('$baseUrl/groups/join');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'code': code}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Tham gia nhóm thất bại: ${response.statusCode}');
    }
  }

  /// Gọi GET /api/groups
  /// Lấy danh sách tất cả nhóm của user
  static Future<List<dynamic>> getGroups(String token) async {
    final url = Uri.parse('$baseUrl/groups');
    final response = await http.get(url, headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    });
    if (response.statusCode == 200) return jsonDecode(response.body) as List<dynamic>;
    throw Exception('Không lấy được danh sách nhóm: ${response.statusCode}');
  }

  /// Gọi PATCH /api/groups/{groupId}/members/{userId}/role
  /// [role] = 'member' | 'treasurer' | 'admin'.
  static Future<Map<String, dynamic>> changeRole(
      String token, String groupId, String userId, String role) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/members/$userId/role');
    final response = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'role': role}),
    );
    if (response.statusCode == 200) return jsonDecode(response.body) as Map<String, dynamic>;
    throw Exception(_errorMessage(response, 'Đổi vai trò thất bại'));
  }

  /// Gọi DELETE /api/groups/{groupId}/members/{userId}
  static Future<Map<String, dynamic>> removeMember(
      String token, String groupId, String userId) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/members/$userId');
    final response = await http.delete(url, headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    });
    if (response.statusCode == 200) return jsonDecode(response.body) as Map<String, dynamic>;
    throw Exception('Xóa thành viên thất bại: ${response.statusCode}');
  }

  /// Gọi POST /api/groups/{groupId}/transactions
  /// Thêm giao dịch Thu hoặc Chi
  static Future<Map<String, dynamic>> addTransaction(
    String token,
    String groupId, {
    required String type, // 'income' hoặc 'expense'
    required int amount,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/transactions');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'type': type,
        'amount': amount,
        'category': category,
        // Chuyển DateTime thành chuỗi ISO 8601 để gửi lên server
        'date': date.toIso8601String(),
        'note': note,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Thêm giao dịch thất bại: ${response.statusCode}');
    }
  }

  /// Gọi POST /api/groups/{groupId}/avatar (multipart/form-data)
  /// Upload ảnh đại diện cho nhóm. Trả về nhóm đã cập nhật (có avatarUrl mới).
  static Future<Map<String, dynamic>> uploadGroupAvatar(
    String token,
    String groupId,
    String filePath,
  ) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/avatar');

    // Multipart request: gửi file thay vì JSON
    final request = http.MultipartRequest('POST', url)
      ..headers['Authorization'] = 'Bearer $token'
      // Tên field "file" phải khớp tham số IFormFile file ở backend
      ..files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Tải ảnh nhóm thất bại: ${response.statusCode}');
    }
  }

  /// Gọi PUT /api/groups/{groupId}/goal
  /// Đặt / cập nhật / xoá mục tiêu quỹ (amount <= 0 để xoá). Chỉ admin.
  /// Trả về nhóm đã cập nhật.
  static Future<Map<String, dynamic>> setGoal(
    String token,
    String groupId, {
    required int amount,
    String? name,
  }) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/goal');
    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'amount': amount, 'name': name}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(_errorMessage(response, 'Đặt mục tiêu thất bại'));
  }

  // ─────────────────────────────────────────
  // Phần SPLIT BILL (chia tiền kiểu Splitwise)
  // ─────────────────────────────────────────

  /// POST /api/groups/{groupId}/splits — tạo một khoản chia.
  /// [shares] là danh sách { userId, amount }; tổng amount phải bằng [totalAmount].
  /// Trả về nhóm đã cập nhật.
  static Future<Map<String, dynamic>> addSplit(
    String token,
    String groupId, {
    required String payerUserId,
    required String title,
    required int totalAmount,
    required DateTime date,
    required List<Map<String, dynamic>> shares,
    String? note,
  }) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/splits');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'payerUserId': payerUserId,
        'title': title,
        'totalAmount': totalAmount,
        'date': date.toIso8601String(),
        'note': note,
        'shares': shares,
      }),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(_errorMessage(response, 'Tạo khoản chia thất bại'));
  }

  /// DELETE /api/groups/{groupId}/splits/{splitId} — xoá khoản chia.
  /// Chỉ người tạo hoặc admin. Trả về nhóm đã cập nhật.
  static Future<Map<String, dynamic>> deleteSplit(
    String token,
    String groupId,
    String splitId,
  ) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/splits/$splitId');
    final response = await http.delete(url, headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(_errorMessage(response, 'Xoá khoản chia thất bại'));
  }

  /// POST /api/groups/{groupId}/settlements — ghi nhận một lần trả nợ.
  /// Trả về nhóm đã cập nhật.
  static Future<Map<String, dynamic>> addSettlement(
    String token,
    String groupId, {
    required String fromUserId,
    required String toUserId,
    required int amount,
    required DateTime date,
    String? note,
  }) async {
    final url = Uri.parse('$baseUrl/groups/$groupId/settlements');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'amount': amount,
        'date': date.toIso8601String(),
        'note': note,
      }),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(_errorMessage(response, 'Ghi nhận trả nợ thất bại'));
  }

  // ─────────────────────────────────────────
  // Phần PROFILE (thông tin cá nhân)
  // ─────────────────────────────────────────

  /// Lấy thông báo lỗi từ body JSON (field "message"), nếu có.
  static String _errorMessage(http.Response res, String fallback) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic> && body['message'] is String) {
        return body['message'] as String;
      }
    } catch (_) {}
    return '$fallback: ${res.statusCode}';
  }

  /// GET /api/profile — lấy thông tin người đang đăng nhập.
  /// Trả về: { id, name, email, avatarUrl }
  static Future<Map<String, dynamic>> getProfile(String token) async {
    final url = Uri.parse('$baseUrl/profile');
    final response = await http.get(url, headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(_errorMessage(response, 'Không lấy được hồ sơ'));
  }

  /// PUT /api/profile — cập nhật tên hiển thị. Trả về user đã cập nhật.
  static Future<Map<String, dynamic>> updateProfile(
    String token,
    String name,
  ) async {
    final url = Uri.parse('$baseUrl/profile');
    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'name': name}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(_errorMessage(response, 'Cập nhật hồ sơ thất bại'));
  }

  /// PUT /api/profile/password — đổi mật khẩu (cần mật khẩu hiện tại).
  static Future<void> changePassword(
    String token,
    String currentPassword,
    String newPassword,
  ) async {
    final url = Uri.parse('$baseUrl/profile/password');
    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response, 'Đổi mật khẩu thất bại'));
    }
  }

  /// POST /api/profile/avatar (multipart/form-data) — upload ảnh đại diện.
  /// Trả về user đã cập nhật (có avatarUrl mới).
  static Future<Map<String, dynamic>> uploadUserAvatar(
    String token,
    String filePath,
  ) async {
    final url = Uri.parse('$baseUrl/profile/avatar');
    final request = http.MultipartRequest('POST', url)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(_errorMessage(response, 'Tải ảnh đại diện thất bại'));
  }
}