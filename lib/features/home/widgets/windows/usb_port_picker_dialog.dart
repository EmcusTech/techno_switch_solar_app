import 'dart:async';

import 'package:flutter/material.dart';
import 'package:Technoswitch/usb/usb_cdc_link.dart';
import 'package:Technoswitch/usb/usb_com_port.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

Future<UsbComPort?> showUsbPortPicker(BuildContext context) {
  return showDialog<UsbComPort>(
    context: context,
    builder: (_) => const UsbPortPickerDialog(),
  );
}

class UsbPortPickerDialog extends StatefulWidget {
  const UsbPortPickerDialog({super.key});

  @override
  State<UsbPortPickerDialog> createState() => _UsbPortPickerDialogState();
}

class _UsbPortPickerDialogState extends State<UsbPortPickerDialog> {
  Timer? _refreshTimer;
  List<UsbComPort> _ports = const [];

  @override
  void initState() {
    super.initState();
    _reload();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _reload(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _reload() {
    final ports = UsbCdcLink.listPorts();
    if (!mounted) return;
    setState(() => _ports = ports);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ColorConstants.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                StringConstants.usbSerialDevicesTitle,
                style: StyleConstants.textDark18w700Style,
              ),
              const SizedBox(height: 6),
              Text(
                StringConstants.scanForConnectedUSBSolarDevices,
                style: StyleConstants.textMuted14w400Style,
              ),
              const SizedBox(height: 16),
              Flexible(
                child:
                    _ports.isEmpty
                        ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            'No USB serial ports found. Plug in the panel and it will appear here.',
                            textAlign: TextAlign.center,
                            style: StyleConstants.textMuted14w400Style,
                          ),
                        )
                        : ListView.separated(
                          shrinkWrap: true,
                          itemCount: _ports.length,
                          separatorBuilder:
                              (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final port = _ports[index];
                            return Material(
                              color: ColorConstants.backgroundSubtle,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => Navigator.of(context).pop(port),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        port.label,
                                        style:
                                            StyleConstants.textDark14w700Style,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        port.subtitle,
                                        style:
                                            StyleConstants.textMuted12w400Style,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    StringConstants.cancel,
                    style: StyleConstants.primary14w600Style,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
