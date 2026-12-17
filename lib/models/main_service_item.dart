import 'package:flutter/material.dart';

class MainServiceItem {
  final IconData icon;
  final String titleKey;
  final String descKey;
  final String route;
  final String featureId; // Remote config feature ID

  const MainServiceItem({
    required this.icon,
    required this.titleKey,
    required this.descKey,
    required this.route,
    this.featureId = '', // Empty means always show
  });
}

List<MainServiceItem> getMainServices() => const [
  MainServiceItem(
    icon: Icons.layers,
    titleKey: 'dashboard.serviceCatalogue',
    descKey: 'dashboard.serviceCatalogueDesc',
    route: 'services',
    featureId: 'serviceCatelog',
  ),
  MainServiceItem(
    icon: Icons.payment,
    titleKey: 'dashboard.quickPay',
    descKey: 'quickPayDescription',
    route: 'quickPay',
    featureId: 'quickpay',
  ),
  MainServiceItem(
    icon: Icons.navigation,
    titleKey: 'myAddress.title',
    descKey: 'myAddress.subtitle',
    route: 'myaddress',
    featureId: 'myAddress',
  ),
  MainServiceItem(
    icon: Icons.home_work,
    titleKey: 'myLand.title',
    descKey: 'myLand.titleDesc',
    route: 'myland',
    featureId: 'myland',
  ),
  MainServiceItem(
    icon: Icons.park,
    titleKey: 'dashboard.thinkGreen',
    descKey: 'dashboard.thinkGreenDesc',
    route: 'thinkgreen',
    featureId: 'thinkgreen',
  ),
  MainServiceItem(
    icon: Icons.report,
    titleKey: 'dashboard.SuggestionsComplaints',
    descKey: 'dashboard.fazzahDescription',
    route: 'suggestionsAndcomplaints',
    featureId: 'suggestionsAndcomplaints',
  ),
  MainServiceItem(
    icon: Icons.assignment_outlined,
    titleKey: 'dashboard.ejaar',
    descKey: 'dashboard.ejaarDesc',
    route: 'ejaar',
    featureId: 'ejaar',
  ),
  MainServiceItem(
    icon: Icons.lightbulb_outline,
    titleKey: 'ideas.title',
    descKey: 'ideas.subtitle',
    route: 'ideas',
    featureId: 'ideas',
  ),
  MainServiceItem(
    icon: Icons.meeting_room,
    titleKey: 'dashboard.tawasul',
    descKey: 'dashboard.tawasulDescription',
    route: 'tawasul',
    featureId: 'tawasul',
  ),

  MainServiceItem(
    icon: Icons.business_rounded,
    titleKey: 'dashboard.rukhsati',
    descKey: 'dashboard.rukhsatiDesc',
    route: 'rukhsati',
    featureId: 'rukhsati',
  ),
];
