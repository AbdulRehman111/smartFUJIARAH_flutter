// lib/providers/news_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/news_model.dart';
import 'package:smartfujairah/services/info/media_news_service.dart';

final newsProvider = FutureProvider<NewsResponse>((ref) async {
  return NewsService.fetchNews();
});

final eventsProvider = FutureProvider<List<EventItem>>((ref) async {
  return NewsService.fetchEvents();
});
