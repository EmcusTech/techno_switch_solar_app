import 'package:Technoswitch/models/log_model.dart';
import 'package:Technoswitch/models/site_model.dart';
import 'package:Technoswitch/utils/site_service.dart';

class SiteArgs {
  const SiteArgs({
    required this.site,
    required this.siteWithLogCount,
  });

  final SiteModel site;
  final SiteWithLogCount siteWithLogCount;
}

class SiteDetailArgs {
  const SiteDetailArgs({required this.siteWithLogCount});

  final SiteWithLogCount siteWithLogCount;
}

class SimpleSiteCreationArgs {
  const SimpleSiteCreationArgs({
    required this.retrievedLogs,
    this.panelName,
    this.panelVersionNo,
    this.panelId,
    this.linkType,
    this.returnCreatedSiteId = false,
  });

  final List<LogModel> retrievedLogs;
  final String? panelName;
  final String? panelVersionNo;
  final String? panelId;

  /// Stored device type when this flow creates the panel. Null keeps the id heuristic.
  final String? linkType;
  final bool returnCreatedSiteId;
}
