/// Land Plot Info Model
class LandPlotInfo {
  final String areaName; // Al Gurfa
  final String plotType; // Residential-Commercial
  final String plotId; // 12
  final String plotCode; // 5710
  final String plotArea; // 0.00000000
  final String blockCode; // A
  // final String kmlURL; // KML
  final Coordinates coordinates;

  LandPlotInfo({
    required this.areaName,
    required this.plotType,
    required this.plotId,
    required this.plotCode,
    required this.plotArea,
    required this.blockCode,
    required this.coordinates,
    // required this.kmlURL,
  });
}

class Coordinates {
  final double latitude;
  final double longitude;

  Coordinates({required this.latitude, required this.longitude});
}
