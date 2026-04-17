import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'storage_service.dart';
import '../models/product_models.dart';
import '../models/order_model.dart';

class ApiService {
  static const String baseUrl = 'https://api.etres.my.id/api/v1';

  
  static Future<Map<String, String>> _getHeaders() async {
    final token = await StorageService.getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // --- 1. LOGIN PIN ---
  static Future<Map<String, dynamic>> loginPin(String pin, int outletId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login-pin'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json'
        },
        body: jsonEncode({'pin': pin, 'outlet_id': outletId}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final user = data['user'];
        
        await StorageService.saveToken(data['token']);
        await StorageService.saveCashierName(user['name'] ?? "Kasir");
        await StorageService.saveOutletId(outletId);
        
        if (user['image'] != null) {
          await StorageService.saveProfilePhoto(user['image'].toString());
        } else {
          await StorageService.saveProfilePhoto(""); 
        }

        final role = user['role'] ?? "Cashier";
        await StorageService.saveUserRole(role.toString());

        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': data['message'] ?? 'PIN Salah!'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Koneksi error: $e'};
    }
  }

  // --- 2. GET CATEGORIES ---
  static Future<List<dynamic>> getCategories() async {
    try {
      final headers = await _getHeaders();
      final int? outletId = await StorageService.getOutletId(); 

      final response = await http.get(
        Uri.parse('$baseUrl/categories?outlet_id=$outletId&per_page=100'), 
        headers: headers,
      );

      final result = jsonDecode(response.body);
      if (result['data'] != null) {
        if (result['data'] is List) return result['data'];
        if (result['data']['data'] is List) return result['data']['data'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // --- 3. GET PRODUCTS ---
  static Future<List<Product>> getProducts() async {
    try {
      final headers = await _getHeaders();
      final int? outletId = await StorageService.getOutletId();

      final response = await http.get(
        Uri.parse('$baseUrl/products?outlet_id=$outletId&per_page=100'),
        headers: headers,
      );

      final result = jsonDecode(response.body);
      if (result['data'] != null) {
        List<dynamic> productList = (result['data'] is List) 
            ? result['data'] 
            : result['data']['data'] ?? [];
        return productList.map((json) => Product.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // --- 4. SUBMIT ORDER & CHECKOUT ---
  static Future<Map<String, dynamic>> submitOrder(Map<String, dynamic> orderData) async {
    try {
      final headers = await _getHeaders();
      final int? outletId = await StorageService.getOutletId();

      orderData['outlet_id'] = outletId;

      final response = await http.post(
        Uri.parse('$baseUrl/orders/checkout'), 
        headers: headers,
        body: jsonEncode(orderData),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {'success': true};
      } else {
        return {
          'success': false, 
          'message': result['message'] ?? 'Gagal Simpan'
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // --- 5. API HISTORY TRANSACTIONS ---
  static Future<List<Order>> fetchHistory() async {
    try {
      final headers = await _getHeaders();
      final int? outletId = await StorageService.getOutletId();
      
      final response = await http.get(
        Uri.parse('$baseUrl/history-transactions?outlet_id=$outletId&per_page=100'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = jsonDecode(response.body);
        List<dynamic> data = [];
        
        if (result['data'] is List) {
          data = result['data'];
        } else if (result['data'] != null && result['data']['data'] is List) {
          data = result['data']['data'];
        }
        
        return data.map((json) => Order.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint("Error fetching history: $e");
      return [];
    }
  }

  // FIXED: Sesuai instruksi backend, langsung parse object tanpa ['data']
  static Future<Order?> fetchHistoryDetail(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/history-transactions/$id'), 
        headers: headers
      );

      debugPrint("Fetching Detail ID: $id | Status: ${response.statusCode}");
      
      if (response.statusCode == 200) {
        final jsonBody = jsonDecode(response.body);
        
        // Langsung parse jsonBody karena Laravel mengirim object langsung
        return Order.fromJson(jsonBody);
      }
    } catch (e) {
      debugPrint("Error API Detail: $e");
    }
    return null;
  }

  // --- 6. VOID / EDIT ITEM ---
  static Future<Map<String, dynamic>> voidOrEditItem({
    required int itemId,
    required int orderId, 
    required int newQty, 
    required String reason
  }) async {
    try {
    final url = Uri.parse('$baseUrl/order-items/$itemId/void-items');
    print("Mencoba Void ke URL: $url"); // Cek di console apakah ID-nya benar

    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'order_id': orderId,
        'qty': newQty,
        'notes': reason, // Pakai 'notes' karena backend simpan di metadata
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return {'success': true};
    } else {
      // Jika 404 lagi, berarti ID atau URL-nya masih salah
      final msg = json.decode(response.body)['message'] ?? 'Gagal simpan';
      return {'success': false, 'message': msg};
    }
  } catch (e) {
    return {'success': false, 'message': 'Terjadi kesalahan: $e'};
  }
}
  

  // --- 7. UPDATE ITEM STATUS (STATION) ---
  static Future<Map<String, dynamic>> updateItemStatus(int itemId, String status) async {
    try {
      final headers = await _getHeaders();
      final response = await http.patch(
        Uri.parse('$baseUrl/order-items/$itemId/status'),
        headers: headers,
        body: jsonEncode({'status': status}),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        final data = jsonDecode(response.body);
        return {'success': false, 'message': data['message'] ?? 'Gagal update status'};
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // --- 8. GET STATIONS & OUTLETS ---
  static Future<List<dynamic>> getStations() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/stations'),
        headers: headers,
      );

      final result = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return result['data'] is List ? result['data'] : result['data']['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getOutlets() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/outlets'), 
        headers: {'Accept': 'application/json'},
      );

      final result = jsonDecode(response.body);
      if (response.statusCode == 200) {
        if (result['data'] != null) {
          return result['data'] is List ? result['data'] : result['data']['data'] ?? [];
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}