// Model for Subscribed Campaign (Updated to match your API response)
class SubscribedCampaign {
  final String id;
  final String campaignName;
  final String campaignNameAr;

  SubscribedCampaign({
    required this.id,
    required this.campaignName,
    required this.campaignNameAr,
  });

  factory SubscribedCampaign.fromJson(Map<String, dynamic> json) {
    return SubscribedCampaign(
      id: json['Capaign']?.toString() ?? '',
      campaignName: json['CapaignName']?.toString() ?? 'Campaign',
      campaignNameAr: json['CapaignNameAr']?.toString() ?? 'حملة',
    );
  }
}
