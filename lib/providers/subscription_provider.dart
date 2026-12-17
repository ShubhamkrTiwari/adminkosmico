import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../config/api_config.dart';
import '../models/subscription.dart';

class SubscriptionProvider extends ChangeNotifier {
  final ApiClient _apiClient = ApiClient();
  List<Subscription> _subscriptions = [];
  bool _isLoading = false;
  String? _error;

  List<Subscription> get subscriptions => _subscriptions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  double _subscriptionAmount = 149.0;
  double get subscriptionAmount => _subscriptionAmount;

  DateTime? _lastFetchTime;
  DateTime? _lastAmountFetchTime;
  static const Duration _cacheDuration = Duration(minutes: 10);

  bool _isCacheValid(DateTime? lastFetch) {
    if (lastFetch == null) return false;
    return DateTime.now().difference(lastFetch) < _cacheDuration;
  }

  Future<void> fetchSubscriptionAmount() async {
    if (_isCacheValid(_lastAmountFetchTime)) {
      debugPrint('Using cached subscription amount');
      return;
    }
    try {
      final response = await _apiClient.get('/api/settings/subscription-amount');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['subscriptionAmount'] != null) {
          _subscriptionAmount = (data['subscriptionAmount'] as num).toDouble();
        } else if (data['data'] != null && data['data']['amount'] != null) {
          _subscriptionAmount = (data['data']['amount'] as num).toDouble();
        }
        _lastAmountFetchTime = DateTime.now();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Fetch subscription amount error: $e');
    }
  }

  Future<bool> updateSubscriptionAmount(double amount) async {
    try {
      final response = await _apiClient.put('/api/settings/subscription-amount', {'amount': amount});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['subscriptionAmount'] != null) {
          _subscriptionAmount = (data['subscriptionAmount'] as num).toDouble();
        } else {
          _subscriptionAmount = amount;
        }
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Update subscription amount error: $e');
    }
    return false;
  }

  Future<void> fetchSubscriptions() async {
    if (_isCacheValid(_lastFetchTime)) {
      debugPrint('Using cached subscriptions');
      return;
    }
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(ApiConfig.subscriptions);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final subscriptionsList = data['data']['subscriptions'];
          if (subscriptionsList != null) {
            _subscriptions = (subscriptionsList as List)
                .map((json) => Subscription.fromJson(json))
                .toList();
          }
        }
        _lastFetchTime = DateTime.now();
      } else {
        _error = 'Failed to fetch subscriptions';
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Fetch subscriptions error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createSubscription(Subscription subscription) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(ApiConfig.subscriptionsAdmin, subscription.toJson());
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        await fetchSubscriptions();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _error = data['message'] ?? 'Failed to create subscription';
        return false;
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Create subscription error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateSubscription(String id, Subscription subscription) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiClient.put('${ApiConfig.subscriptionsAdmin}/$id', subscription.toJson());
      
      if (response.statusCode == 200) {
        await fetchSubscriptions();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _error = data['message'] ?? 'Failed to update subscription';
        return false;
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Update subscription error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteSubscription(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiClient.delete('${ApiConfig.subscriptionsAdmin}/$id');
      
      if (response.statusCode == 200) {
        await fetchSubscriptions();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _error = data['message'] ?? 'Failed to delete subscription';
        return false;
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Delete subscription error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
