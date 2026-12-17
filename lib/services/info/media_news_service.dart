import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/models/news_model.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:smartfujairah/network/api_client.dart';

class NewsService {
  static Options get _walletAuthOptions => Options(
    headers: {
      'Authorization':
          'Basic ${base64Encode(utf8.encode('$walletNewUsername:$walletNewPassword'))}',
    },
  );

  static Future<NewsResponse> fetchNews() async {
    try {
      final response = await ApiClient.request(
        url: Urls.news,
        type: ApiType.wallet,
        options: _walletAuthOptions,
      );

      if (response.statusCode == 200) {
        dynamic data = response.data;
        if (data is String) {
          data = jsonDecode(data);
        }
        if (data is Map<String, dynamic>) {
          return NewsResponse.fromJson(data);
        }
      }
      throw Exception('Failed to load news (${response.statusCode})');
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw Exception('Connection timed out. Please try again.');
      }
      if (e.type == DioExceptionType.connectionError) {
        throw Exception('No internet connection.');
      }
      throw Exception('Failed to load news: ${e.message}');
    } catch (e) {
      rethrow;
    }
  }

  static Future<List<EventItem>> fetchEvents() async {
    try {
      final response = await ApiClient.request(
        url: Urls.events,
        type: ApiType.wallet,
        options: _walletAuthOptions,
      );

      if (response.statusCode == 200) {
        dynamic data = response.data;
        if (data is String) {
          data = jsonDecode(data);
        }
        if (data is List) {
          return data
              .map((e) => EventItem.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
      throw Exception('Failed to load events (${response.statusCode})');
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw Exception('Connection timed out. Please try again.');
      }
      if (e.type == DioExceptionType.connectionError) {
        throw Exception('No internet connection.');
      }
      throw Exception('Failed to load events: ${e.message}');
    } catch (e) {
      rethrow;
    }
  }
}
