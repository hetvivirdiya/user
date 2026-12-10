import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/product_model.dart';
import '../models/user_model.dart';

class ApiService {
  static const String userAddUrl = 'https://shivaay.us.cc/Project2/user_add.php';
  static const String userViewUrl = 'https://shivaay.us.cc/Project2/user_view.php';
  static const String viewProductsUrl = 'https://shivaay.us.cc/Project2/view.php';
  static const String updateProductUrl = 'https://shivaay.us.cc/Project2/update.php';

  /// Fetch all registered users from live API (user_view.php)
  static Future<List<UserModel>> fetchUsers() async {
    try {
      final response = await http.get(Uri.parse(userViewUrl)).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final dynamic jsonResponse = json.decode(response.body);

        List<dynamic> list = [];
        if (jsonResponse is List) {
          list = jsonResponse;
        } else if (jsonResponse is Map<String, dynamic>) {
          if (jsonResponse.containsKey('data') && jsonResponse['data'] is List) {
            list = jsonResponse['data'];
          } else if (jsonResponse.containsKey('users') && jsonResponse['users'] is List) {
            list = jsonResponse['users'];
          }
        }

        return list.map((item) => UserModel.fromJson(item)).toList();
      } else {
        throw Exception('Failed to fetch users. Status code: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Verify login credentials (email & password) against user_view.php live API
  static Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      final users = await fetchUsers();

      final cleanEmail = email.trim().toLowerCase();
      final cleanPassword = password.trim();

      // Find matching user with same email and password
      final matchedUser = users.firstWhere(
        (user) =>
            user.email.trim().toLowerCase() == cleanEmail &&
            user.password.trim() == cleanPassword,
        orElse: () => UserModel(name: '', email: '', password: '', mobileno: ''),
      );

      if (matchedUser.email.isNotEmpty) {
        return {
          'success': true,
          'message': 'Login successful!',
          'user': matchedUser,
        };
      } else {
        return {
          'success': false,
          'message': 'Invalid email or password. Please try again.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Connection error: ${e.toString()}',
      };
    }
  }

  /// Register / Add user API call (user_add.php)
  /// Fields: name, email, password, mobileno
  static Future<Map<String, dynamic>> addUser({
    required String name,
    required String email,
    required String password,
    required String mobileno,
  }) async {
    try {
      final uri = Uri.parse(userAddUrl);

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'name': name,
          'email': email,
          'password': password,
          'mobileno': mobileno,
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'User registered successfully!',
          'data': response.body,
        };
      } else {
        // Fallback: try GET request if POST is rejected
        final getUri = Uri.parse(userAddUrl).replace(queryParameters: {
          'name': name,
          'email': email,
          'password': password,
          'mobileno': mobileno,
        });

        final getResponse = await http.get(getUri).timeout(const Duration(seconds: 15));
        if (getResponse.statusCode == 200) {
          return {
            'success': true,
            'message': 'User registered successfully!',
            'data': getResponse.body,
          };
        }

        return {
          'success': false,
          'message': 'Failed to add user. Server returned status: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Connection error: ${e.toString()}',
      };
    }
  }

  /// Update product quantity on live API server (update.php)
  static Future<bool> updateProductQuantity({
    required String id,
    required int newQuantity,
    required String pname,
    required double dprice,
    required double fprice,
  }) async {
    try {
      final uri = Uri.parse(updateProductUrl);

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'id': id,
          'quantity': newQuantity.toString(),
          'pname': pname,
          'dprice': dprice.toStringAsFixed(0),
          'fprice': fprice.toStringAsFixed(0),
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return true;
      } else {
        // Fallback: try GET query parameters
        final getUri = uri.replace(queryParameters: {
          'id': id,
          'quantity': newQuantity.toString(),
          'pname': pname,
          'dprice': dprice.toStringAsFixed(0),
          'fprice': fprice.toStringAsFixed(0),
        });

        final getResponse = await http.get(getUri).timeout(const Duration(seconds: 15));
        return getResponse.statusCode == 200;
      }
    } catch (e) {
      return false;
    }
  }

  /// Fetch products from live API (view.php)
  static Future<List<ProductModel>> fetchProducts() async {
    try {
      final response = await http.get(Uri.parse(viewProductsUrl)).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final dynamic jsonResponse = json.decode(response.body);

        List<dynamic> list = [];
        if (jsonResponse is List) {
          list = jsonResponse;
        } else if (jsonResponse is Map<String, dynamic>) {
          if (jsonResponse.containsKey('data') && jsonResponse['data'] is List) {
            list = jsonResponse['data'];
          } else if (jsonResponse.containsKey('products') && jsonResponse['products'] is List) {
            list = jsonResponse['products'];
          }
        }

        return list.map((item) => ProductModel.fromJson(item)).toList();
      } else {
        throw Exception('Failed to load products. Status code: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }
}
