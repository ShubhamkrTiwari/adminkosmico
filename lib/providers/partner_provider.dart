import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../core/api_client.dart';
import '../config/api_config.dart';
import '../models/partner.dart';

class PartnerProvider extends ChangeNotifier {
  final ApiClient _apiClient = ApiClient();

  List<Partner> _partners = [];
  PartnerStats? _stats;

  bool _isLoading = false;
  bool _isStatsLoading = false;
  String? _error;

  int _total = 0;
  int _page = 1;
  int _pages = 1;
  int _limit = 10;
  int _count = 0;

  String _searchQuery = '';
  String? _selectedStatus;
  DateTime? _startDate;
  DateTime? _endDate;

  List<Partner> get partners => _partners;
  PartnerStats? get stats => _stats;
  bool get isLoading => _isLoading;
  bool get isStatsLoading => _isStatsLoading;
  String? get error => _error;

  int get total => _total;
  int get page => _page;
  int get pages => _pages;
  int get limit => _limit;
  int get count => _count;

  String get searchQuery => _searchQuery;
  String? get selectedStatus => _selectedStatus;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;

  void setSearchQuery(String query) {
    _searchQuery = query;
  }

  void setStatusFilter(String? status) {
    _selectedStatus = status;
  }

  void setDateRange(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedStatus = null;
    _startDate = null;
    _endDate = null;
  }

  Future<void> fetchPartners({
    int page = 1,
    int limit = 10,
    String? search,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    _page = page;
    _limit = limit;
    if (search != null) _searchQuery = search;
    if (status != null || status == null) _selectedStatus = status;
    if (startDate != null) _startDate = startDate;
    if (endDate != null) _endDate = endDate;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final queryParams = <String, String>{
        'page': _page.toString(),
        'limit': _limit.toString(),
      };

      if (_searchQuery.trim().isNotEmpty) {
        queryParams['search'] = _searchQuery.trim();
      }

      if (_selectedStatus != null && _selectedStatus!.isNotEmpty && _selectedStatus != 'All') {
        queryParams['status'] = _selectedStatus!;
      }

      if (_startDate != null) {
        queryParams['startDate'] = _startDate!.toIso8601String();
      }

      if (_endDate != null) {
        queryParams['endDate'] = _endDate!.toIso8601String();
      }

      final List<String> candidateEndpoints = [
        ApiConfig.partners,
        '/api/admin/partners',
        '/admin/partners',
        '/api/partners',
        '/partners',
      ];

      http.Response? response;
      for (final endpoint in candidateEndpoints) {
        final Uri uri = Uri.parse(endpoint).replace(queryParameters: queryParams);
        try {
          debugPrint('PartnerProvider: Trying GET ${uri.toString()}');
          final res = await _apiClient.get(uri.toString());
          debugPrint('PartnerProvider: Status ${res.statusCode} for ${uri.toString()}');
          if (res.statusCode == 200) {
            response = res;
            break;
          }
          if (res.statusCode != 404 && response == null) {
            response = res;
          }
        } catch (e) {
          debugPrint('PartnerProvider error trying $endpoint: $e');
        }
      }

      if (response != null && response.statusCode == 200) {
        debugPrint('PartnerProvider: Response body: ${response.body}');
        final data = jsonDecode(response.body);

        if (data['success'] == true || data['partners'] != null || data['data'] != null || data is List) {
          List<dynamic> list = [];
          if (data['partners'] != null && data['partners'] is List) {
            list = data['partners'];
          } else if (data['data'] != null) {
            if (data['data'] is List) {
              list = data['data'];
            } else if (data['data'] is Map && data['data']['partners'] != null && data['data']['partners'] is List) {
              list = data['data']['partners'];
            } else if (data['data'] is Map && data['data']['docs'] != null && data['data']['docs'] is List) {
              list = data['data']['docs'];
            }
          } else if (data['docs'] != null && data['docs'] is List) {
            list = data['docs'];
          } else if (data is List) {
            list = data;
          }

          _partners = list.map((json) => Partner.fromJson(json)).toList();
          _total = (data['total'] as num?)?.toInt() ?? (data['count'] as num?)?.toInt() ?? _partners.length;
          _page = (data['page'] as num?)?.toInt() ?? _page;
          _pages = (data['pages'] as num?)?.toInt() ?? 1;
          _limit = (data['limit'] as num?)?.toInt() ?? _limit;
          _count = (data['count'] as num?)?.toInt() ?? _partners.length;

          _error = null;
        } else {
          _error = data['message'] ?? 'Failed to load partners';
        }
      } else if (response != null) {
        String msg = 'Failed to fetch partners (${response.statusCode})';
        try {
          final errData = jsonDecode(response.body);
          if (errData['message'] != null) {
            msg = errData['message'];
          }
        } catch (_) {}
        _error = msg;
      } else {
        _error = 'Failed to fetch partners (Server not reachable)';
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Fetch partners error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchStats() async {
    _isStatsLoading = true;
    notifyListeners();

    try {
      final List<String> candidateEndpoints = [
        ApiConfig.partnerStats,
        '/api/admin/partners/stats',
        '/admin/partners/stats',
        '/api/partners/stats',
        '/partners/stats',
      ];

      http.Response? response;
      for (final endpoint in candidateEndpoints) {
        try {
          final res = await _apiClient.get(endpoint);
          if (res.statusCode == 200) {
            response = res;
            break;
          }
          if (res.statusCode != 404 && response == null) {
            response = res;
          }
        } catch (_) {}
      }

      if (response != null && response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true || data['byStatus'] != null) {
          _stats = PartnerStats.fromJson(data);
        }
      }
    } catch (e) {
      debugPrint('Fetch partner stats error: $e');
    } finally {
      _isStatsLoading = false;
      notifyListeners();
    }
  }

  Future<Partner?> getPartnerById(String id) async {
    try {
      final List<String> candidateEndpoints = [
        '${ApiConfig.partners}/$id',
        '/api/admin/partners/$id',
        '/admin/partners/$id',
      ];

      for (final endpoint in candidateEndpoints) {
        final response = await _apiClient.get(endpoint);
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final partnerJson = data['partner'] ?? data['data'];
          if (partnerJson != null) {
            return Partner.fromJson(partnerJson);
          }
        }
      }
    } catch (e) {
      debugPrint('Get partner by ID error: $e');
    }
    return null;
  }

  Future<bool> updatePartnerStatusAndNotes(
    String id, {
    required String status,
    String? adminNotes,
  }) async {
    try {
      final body = {
        'status': status,
        'adminNotes': adminNotes ?? '',
      };

      final List<String> candidateEndpoints = [
        '${ApiConfig.partners}/$id',
        '/api/admin/partners/$id',
        '/admin/partners/$id',
        '${ApiConfig.partners}/$id/status',
        '/api/admin/partners/$id/status',
        '/admin/partners/$id/status',
      ];

      for (final endpoint in candidateEndpoints) {
        // Try PUT
        try {
          final resPut = await _apiClient.put(endpoint, body);
          if (resPut.statusCode == 200 || resPut.statusCode == 201) {
            _updateLocalPartnerState(id, status, adminNotes);
            return true;
          }
        } catch (_) {}

        // Try PATCH
        try {
          final resPatch = await _apiClient.patch(endpoint, body);
          if (resPatch.statusCode == 200 || resPatch.statusCode == 201) {
            _updateLocalPartnerState(id, status, adminNotes);
            return true;
          }
        } catch (_) {}

        // Try POST
        try {
          final resPost = await _apiClient.post(endpoint, body);
          if (resPost.statusCode == 200 || resPost.statusCode == 201) {
            _updateLocalPartnerState(id, status, adminNotes);
            return true;
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Update partner error: $e');
    }
    return false;
  }

  void _updateLocalPartnerState(String id, String status, String? adminNotes) {
    final index = _partners.indexWhere((p) => p.id == id);
    if (index != -1) {
      _partners[index] = _partners[index].copyWith(
        status: status,
        adminNotes: adminNotes,
      );
    }
    fetchStats();
    notifyListeners();
  }

  Future<bool> deletePartner(String id) async {
    try {
      final List<String> candidateEndpoints = [
        '${ApiConfig.partners}/$id',
        '/api/admin/partners/$id',
        '/admin/partners/$id',
      ];

      for (final endpoint in candidateEndpoints) {
        final response = await _apiClient.delete(endpoint);
        if (response.statusCode == 200) {
          _partners.removeWhere((p) => p.id == id);
          if (_total > 0) _total--;
          await fetchStats();
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('Delete partner error: $e');
    }
    return false;
  }

  Future<String?> exportCsv() async {
    try {
      final queryParams = <String, String>{};
      if (_searchQuery.trim().isNotEmpty) {
        queryParams['search'] = _searchQuery.trim();
      }
      if (_selectedStatus != null && _selectedStatus!.isNotEmpty && _selectedStatus != 'All') {
        queryParams['status'] = _selectedStatus!;
      }
      if (_startDate != null) {
        queryParams['startDate'] = _startDate!.toIso8601String();
      }
      if (_endDate != null) {
        queryParams['endDate'] = _endDate!.toIso8601String();
      }

      final List<String> candidateEndpoints = [
        ApiConfig.partnerExport,
        '/api/admin/partners/export',
        '/admin/partners/export',
      ];

      for (final endpoint in candidateEndpoints) {
        final Uri uri = Uri.parse(endpoint).replace(queryParameters: queryParams);
        final response = await _apiClient.get(uri.toString());
        if (response.statusCode == 200) {
          return response.body;
        }
      }
    } catch (e) {
      debugPrint('Export partners CSV error: $e');
    }
    return null;
  }
}
