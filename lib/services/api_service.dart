import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/product_model.dart';

class ApiService {
  static const String userAddUrl = 'https://shivaay.us.cc/Project2/user_add.php';
  static const String viewProductsUrl = 'https://shivaay.us.cc/Project2/view.php';

  /// Register / Add user API call
  /// Fields: name, email, password, mobileno
  static Future<Map<String, dynamic>> addUser({
    required String name,
    required String email,
    required String password,
    required String mobileno,
  }) async {
    try {
      // Send as POST form body and query params to ensure backend compatibility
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
          'message': 'User added successfully!',
          'data': response.body,
        };
      } else {
        // Fallback: try GET request if POST is rejected by server config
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
            'message': 'User added successfully!',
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

  /// Fetch products from live API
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
