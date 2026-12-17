import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../config/api_config.dart';
import '../models/lead.dart';

class LeadProvider extends ChangeNotifier {
  final ApiClient _apiClient = ApiClient();
  List<Lead> _leads = [];
  bool _isLoading = false;
  String? _error;

  List<Lead> get leads => _leads;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchLeads() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(ApiConfig.leads);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> leadsList = [];
        if (data['success'] == true && data['leads'] != null) {
          leadsList = data['leads'];
        } else if (data['data'] != null) {
          leadsList = data['data'];
        } else if (data is List) {
          leadsList = data;
        }
        _leads = leadsList.map((json) => Lead.fromJson(json)).toList();
      } else {
        _error = 'Failed to fetch leads';
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Fetch leads error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Lead?> getLeadById(String id) async {
    try {
      final response = await _apiClient.get('${ApiConfig.leads}/$id');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final leadJson = data['lead'] ?? data['data'];
        if (leadJson != null) {
          return Lead.fromJson(leadJson);
        }
      }
    } catch (e) {
      debugPrint('Get lead by ID error: $e');
    }
    return null;
  }

  Future<bool> deleteLead(String id) async {
    try {
      final response = await _apiClient.delete('${ApiConfig.leads}/$id');
      if (response.statusCode == 200) {
        _leads.removeWhere((l) => l.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Delete lead error: $e');
    }
    return false;
  }
}
