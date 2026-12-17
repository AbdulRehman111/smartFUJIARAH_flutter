// Data Model
import 'dart:convert';

class myRequestThinkgreenModel {
  final int id;
  final double locationX;
  final double locationY;
  final int customerId;
  final String customerName;
  final String submitTime;
  final String customerMobile;
  final String comments;
  final int statusId;
  final String picturePath;
  final String statusNameAr;
  final String statusNameEn;
  final int type;
  final String refNo;
  final int wasteTypeId;
  final String wasteName;
  final String submitTimeStr;
  final String binTypeName;
  final String requestTypeStr;
  final int requestTypeId;

  myRequestThinkgreenModel({
    required this.id,
    required this.locationX,
    required this.locationY,
    required this.customerId,
    required this.customerName,
    required this.submitTime,
    required this.customerMobile,
    required this.comments,
    required this.statusId,
    required this.picturePath,
    required this.statusNameAr,
    required this.statusNameEn,
    required this.type,
    required this.refNo,
    required this.wasteTypeId,
    required this.wasteName,
    required this.submitTimeStr,
    required this.binTypeName,
    required this.requestTypeStr,
    required this.requestTypeId,
  });

  factory myRequestThinkgreenModel.fromJson(Map<String, dynamic> json) {
    return myRequestThinkgreenModel(
      id: json['Id'] ?? 0,
      locationX: _parseDouble(json['LocationX']),
      locationY: _parseDouble(json['LocationY']),
      customerId: json['CustomerID'] ?? 0,
      customerName: json['CustomerName']?.toString() ?? '',
      submitTime: json['SubmitTime']?.toString() ?? '',
      customerMobile: json['CustomerMobile']?.toString() ?? '',
      comments: _parseComments(json['Comments']),
      statusId: json['Statusid'] ?? 0,
      picturePath: json['PicturePath']?.toString() ?? '',
      statusNameAr: json['StatusNameAr']?.toString() ?? '',
      statusNameEn: json['StatusNameEn']?.toString() ?? '',
      type: json['Type'] ?? 0,
      refNo: json['RefNO']?.toString() ?? '',
      wasteTypeId: json['WasteTypeID'] ?? 0,
      wasteName: json['WasteName']?.toString() ?? '',
      submitTimeStr: json['SubmitTimeStr']?.toString() ?? '',
      binTypeName: json['BinTypeName']?.toString() ?? '',
      requestTypeStr: json['RequestTypeStr']?.toString() ?? '',
      requestTypeId: json['RequestTypeID'] ?? 0,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static String _parseComments(dynamic comments) {
    if (comments == null) return '';
    if (comments is String) {
      // Check if it's JSON array
      if (comments.startsWith('[')) {
        try {
          final List decoded = jsonDecode(comments);
          if (decoded.isNotEmpty && decoded[0] is Map) {
            final Map<String, dynamic> commentData = decoded[0];
            return commentData['comment']?.toString() ?? comments;
          }
        } catch (e) {
          return comments;
        }
      }
      return comments;
    }
    return comments.toString();
  }
}
