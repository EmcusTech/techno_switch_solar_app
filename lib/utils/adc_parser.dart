import 'dart:typed_data';

import 'package:Technoswitch/models/adc_domain_values_model.dart';
import 'package:Technoswitch/models/adc_input_model.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

class AdcParser {
  static const int command = 0x09;
  static const int valueLength = 4;

  /// Reads the 15 sense values from the Techno Switch command data.
  /// Index 0 is VIN_SENSE. Each value is a little-endian float.
  static List<AdcInputModel> parseCommandData(List<int> commandData) {
    final int needed = AdcValues.labels.length * valueLength;
    if (commandData.length < needed) {
      throw Exception(StringConstants.notEnoughADCValues);
    }

    final data = ByteData.sublistView(Uint8List.fromList(commandData));
    final results = <AdcInputModel>[];

    for (var index = 0; index < AdcValues.labels.length; index++) {
      results.add(
        AdcInputModel(
          index: index,
          value: data.getFloat32(index * valueLength, Endian.little),
          fraction: 0,
          unit: 0,
          count: 0,
          valueType: 0,
        ),
      );
    }

    return results;
  }
}
