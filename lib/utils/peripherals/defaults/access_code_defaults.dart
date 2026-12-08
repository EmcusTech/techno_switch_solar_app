import 'package:Technoswitch/models/access_code_mode_model.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

/// Factory defaults for the eight access-code slots.
abstract final class AccessCodeDefaults {
  static const int slotCount = 8;
  static const String commissioningCode = '1974';
  static const String authorisedUserCode = '2020';

  static AccessCodeSetupData slot(int index) {
    switch (index) {
      case 0:
        return const AccessCodeSetupData(
          accessCodeNo: 1,
          accessLevel: 3,
          accessLevelName: StringConstants.commissioning,
          accessCode: commissioningCode,
        );
      case 1:
        return const AccessCodeSetupData(
          accessCodeNo: 2,
          accessLevel: 2,
          accessLevelName: StringConstants.authorisedUser,
          accessCode: authorisedUserCode,
        );
      default:
        return AccessCodeSetupData(accessCodeNo: index + 1);
    }
  }

  static List<AccessCodeSetupData> all() =>
      List.generate(slotCount, slot);
}
