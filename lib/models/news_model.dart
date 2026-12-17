// lib/models/news_model.dart

class NewsResponse {
  final SingleImageInfo? singleImageInfo;
  final List<NewsItem> newsItems;

  NewsResponse({this.singleImageInfo, this.newsItems = const []});

  factory NewsResponse.fromJson(Map<String, dynamic> json) {
    return NewsResponse(
      singleImageInfo: json['SingleImageInfo'] != null
          ? SingleImageInfo.fromJson(json['SingleImageInfo'])
          : null,

      newsItems:
          (json['NewsItems'] as List<dynamic>?)
              ?.map((e) => NewsItem.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class SingleImageInfo {
  final int pageID;
  final int contentID;
  final String title;
  final String body;
  final String fileSource;
  final String newsPic;

  SingleImageInfo({
    required this.pageID,
    required this.contentID,
    required this.title,
    required this.body,
    required this.fileSource,
    required this.newsPic,
  });

  factory SingleImageInfo.fromJson(Map<String, dynamic> json) {
    return SingleImageInfo(
      pageID: json['pageID'] ?? 0,
      contentID: json['contentID'] ?? 0,
      title: (json['ct'] ?? '').toString().trim(),
      body: (json['cb'] ?? '').toString().trim(),
      fileSource: (json['FileSource'] ?? '').toString().trim(),
      newsPic: (json['NewsPic'] ?? '').toString().trim(),
    );
  }
}

class NewsItem {
  final int pageID;
  final int contentID;
  final String title;
  final String body;
  final String fileSource;
  final String newsPic;

  NewsItem({
    required this.pageID,
    required this.contentID,
    required this.title,
    required this.body,
    required this.fileSource,
    required this.newsPic,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      pageID: json['pageID'] ?? 0,
      contentID: json['contentID'] ?? 0,
      title: (json['ct'] ?? '').toString().trim(),
      body: (json['cb'] ?? '').toString().trim(),
      fileSource: (json['FileSource'] ?? '').toString().trim(),
      newsPic: (json['NewsPic'] ?? '').toString().trim(),
    );
  }

  bool get hasBase64Image => newsPic.isNotEmpty;

  String get imageUrl {
    if (fileSource.isEmpty) {
      return '';
    }

    return 'https://portal.fujmun.gov.ae/en/MediaCenter/News/PublishingImages/$fileSource';
  }
}

class EventItem {
  final int pageID;
  final int contentID;
  final String title;
  final String body;
  final List<String> fileSources;
  final String newsPic;

  EventItem({
    required this.pageID,
    required this.contentID,
    required this.title,
    required this.body,
    required this.fileSources,
    required this.newsPic,
  });

  factory EventItem.fromJson(Map<String, dynamic> json) {
    return EventItem(
      pageID: json['pageID'] ?? 0,
      contentID: json['contentID'] ?? 0,

      title: (json['ct'] ?? '').toString().trim(),

      body: (json['cb'] ?? '').toString().trim(),

      fileSources: json['fileSource'] is List
          ? (json['fileSource'] as List)
                .map((e) => e.toString().trim())
                .toList()
          : [],

      newsPic:
          json['EventsPic'] is List && (json['EventsPic'] as List).isNotEmpty
          ? json['EventsPic'][0].toString().trim()
          : '',
    );
  }
}
