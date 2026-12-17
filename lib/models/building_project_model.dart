class BuildingProjectModel {
  final int id;
  final String projectId;
  final String service;
  final int serviceId;

  const BuildingProjectModel({
    required this.id,
    required this.projectId,
    required this.service,
    required this.serviceId,
  });

  factory BuildingProjectModel.fromJson(Map<String, dynamic> json) {
    return BuildingProjectModel(
      id: json['Id'] ?? 0,
      projectId: json['ProjectId'] ?? '',
      service: json['Service'] ?? '',
      serviceId: json['ServiceId'] ?? 0,
    );
  }
}
