// -------------------- Complaint Model --------------------
class Complaint {
  final String refNo;
  final String status;
  final String? submittedDate;
  final String? completionDate;
  final List<String> attachments;
  final String? name;
  final String? subject;
  final String? phone;
  final String? categoryName;
  final String? details;
  final String? branch;
  final String? mainCategory;
  final String? subCategory;
  final String? location;

  Complaint({
    required this.refNo,
    required this.status,
    this.submittedDate,
    this.completionDate,
    required this.attachments,
    this.name,
    this.subject,
    this.phone,
    this.categoryName,
    this.details,
    this.branch,
    this.mainCategory,
    this.subCategory,
    this.location,
  });

  factory Complaint.fromJson(Map<String, dynamic> json) {
    List<String> attachmentsList = [];
    if (json['attachments'] != null) {
      attachmentsList = List<String>.from(json['attachments']).map((e) {
        return e
            .replaceAll(r'\\', '/') // convert backslashes to forward slashes
            .replaceAll(r'///', '/')
            .replaceAll(r'//', '/')
            .replaceAll(r'\$', '%24'); // encode $ if needed
      }).toList();
    } else if (json['attachements'] != null) {
      attachmentsList = List<String>.from(json['attachements']).map((e) {
        return e
            .replaceAll(r'\\', '/')
            .replaceAll(r'///', '/')
            .replaceAll(r'//', '/')
            .replaceAll(r'\$', '%24');
      }).toList();
    }

    String? comment = json['comment'];
    String? name,
        subject,
        phone,
        categoryName,
        details,
        branch,
        mainCategory,
        subCategory,
        location;

    if (comment != null && comment.isNotEmpty) {
      final lines = comment.split('\n');
      for (var line in lines) {
        line = line.trim();
        if (line.startsWith('Name:')) {
          name = line.replaceFirst('Name:', '').trim();
        }
        if (line.startsWith('Subject:')) {
          subject = line.replaceFirst('Subject:', '').trim();
        }
        if (line.startsWith('Phone#')) {
          phone = line.replaceFirst('Phone#', '').trim();
        }
        if (line.startsWith('Category Name:')) {
          categoryName = line.replaceFirst('Category Name:', '').trim();
        }
        if (line.startsWith('Details:')) {
          details = line.replaceFirst('Details:', '').trim();
        }
        if (line.startsWith('Branch:')) {
          branch = line.replaceFirst('Branch:', '').trim();
        }
        if (line.startsWith('Complaint Main Category:')) {
          mainCategory = line
              .replaceFirst('Complaint Main Category:', '')
              .trim();
        }
        if (line.startsWith('Sub Complaint Category:')) {
          subCategory = line.replaceFirst('Sub Complaint Category:', '').trim();
        }
        if (line.startsWith('Location:')) {
          location = line.replaceFirst('Location:', '').trim();
        }
      }
    }

    return Complaint(
      refNo: json['refNo'] ?? "N/A",
      status: json['status'] ?? "Unknown",
      submittedDate: json['submittedDate'],
      completionDate: json['completionDate'],
      attachments: attachmentsList,
      name: name,
      subject: subject,
      phone: phone,
      categoryName: categoryName,
      details: details,
      branch: branch,
      mainCategory: mainCategory,
      subCategory: subCategory,
      location: location,
    );
  }
}
