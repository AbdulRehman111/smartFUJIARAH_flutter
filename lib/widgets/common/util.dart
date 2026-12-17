import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

Widget buildNewsImage(String image, {double? width, double? height}) {
  try {
    if (image.trim().isEmpty) {
      return _defaultNewsImage(width, height);
    }

    image = image.trim();

    // Base64 image
    if (image.startsWith('data:image') ||
        (!image.startsWith('http') && image.length > 100)) {
      String base64String = image;

      // Remove data:image/png;base64,
      // Remove data:image/jpeg;base64,
      if (base64String.contains(",")) {
        base64String = base64String.split(",").last;
      }

      // Remove spaces/new lines from API response
      base64String = base64String
          .replaceAll("\n", "")
          .replaceAll("\r", "")
          .replaceAll(" ", "")
          .trim();

      return Image.memory(
        base64Decode(base64String),
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          debugPrint("Base64 decode error: $error");
          return _defaultNewsImage(width, height);
        },
      );
    }

    // Network image
    if (image.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: image,
        width: width,
        height: height,
        fit: BoxFit.cover,
        placeholder: (context, url) => _imageLoader(width, height),
        errorWidget: (context, url, error) {
          debugPrint("Network image error: $error");
          return _defaultNewsImage(width, height);
        },
      );
    }

    return _defaultNewsImage(width, height);
  } catch (e) {
    debugPrint("News Image Error: $e");
    return _defaultNewsImage(width, height);
  }
}

Widget _defaultNewsImage(double? width, double? height) {
  return Image.asset(
    'assets/icons/fujmun.png',
    width: width,
    height: height,
    fit: BoxFit.cover,
  );
}

Widget _imageLoader(double? width, double? height) {
  return Container(
    width: width,
    height: height,
    color: Colors.grey.shade200,
    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
  );
}
