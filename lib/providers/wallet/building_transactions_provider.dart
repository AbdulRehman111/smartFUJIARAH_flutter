// ── Provider ──────────────────────────────────────────────────
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/building_permit_model.dart';
import 'package:smartfujairah/models/building_project_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

typedef PermitParams = ({String custId, int custType, String lang});
typedef ProjectParams = ({String custId, String custType});

final buildingPermitsProvider =
    FutureProvider.family<List<BuildingPermitModel>, PermitParams>(
      (ref, p) => Apis.fetchBuildingPermits(
        customerId: p.custId,
        custType: p.custType,
        lang: p.lang,
      ),
    );
final buildingProjectsProvider =
    FutureProvider.family<List<BuildingProjectModel>, ProjectParams>(
      (ref, p) => Apis.fetchBuildingProjects(
        customerId: p.custId,
        customerType: p.custType,
      ),
    );
