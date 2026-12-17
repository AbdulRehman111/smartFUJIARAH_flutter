int getFileType(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  switch (ext) {
    // Images
    case 'jpg':
    case 'jpeg':
    case 'png':
      return 1;

    // Audio
    case 'mp3':
      return 2;

    // Video
    case 'mp4':
    case 'mov':
    case 'avi':
    case 'mkv':
      return 3;

    // Documents
    case 'pdf':
    case 'doc':
    case 'docx':
    case 'xls':
    case 'xlsx':
    case 'ppt':
    case 'pptx':
      return 4;

    default:
      return 0; // unknown type instead of assuming image
  }
}
