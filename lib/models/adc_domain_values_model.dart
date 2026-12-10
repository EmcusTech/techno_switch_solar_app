import 'package:Technoswitch/models/adc_input_model.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

/// Sense channels in payload-index order.
class AdcValues {
  static const List<String> labels = [
    'VIN_SENSE',
    'VAUX_SENSE',
    'SND1_SENSE',
    'SND2_SENSE',
    'SND3_SENSE',
    'ZONE1_SENSE',
    'ZONE2_SENSE',
    'ZONE3_SENSE',
    'DISCH_SENSE',
    'EARTH_SENSE',
    'WD_RESET',
    'BATTERY_SENSE',
    'SUPPLY_SENSE',
    'INP2_SENSE',
    'INP1_SENSE',
  ];

  final List<double> values;

  const AdcValues(this.values);

  factory AdcValues.fromList(List<AdcInputModel> data) {
    if (data.length < labels.length) {
      throw Exception(StringConstants.notEnoughADCValues);
    }

    return AdcValues([
      for (var index = 0; index < labels.length; index++) data[index].value,
    ]);
  }

  Map<String, double> toCache() {
    return {
      for (var index = 0; index < labels.length; index++)
        labels[index]: values[index],
    };
  }
}
