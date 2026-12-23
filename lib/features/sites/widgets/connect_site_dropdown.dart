import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:Technoswitch/models/site_model.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

class ConnectSiteDropdown extends StatefulWidget {
  const ConnectSiteDropdown({
    super.key,
    required this.sites,
    required this.selectedId,
    required this.onChanged,
  });

  final List<SiteModel> sites;
  final int? selectedId;
  final ValueChanged<SiteModel> onChanged;

  @override
  State<ConnectSiteDropdown> createState() => _ConnectSiteDropdownState();
}

class _ConnectSiteDropdownState extends State<ConnectSiteDropdown> {
  final TextEditingController _searchController = TextEditingController();

  bool get _enableSearch => widget.sites.length > 8;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectable = widget.sites
        .where((site) => site.id != null)
        .toList(growable: false);
    final valueStyle = StyleConstants.textDark14w500Style;

    return SizedBox(
      height: 42,
      child: DropdownButtonFormField2<int>(
        isExpanded: true,
        value: widget.selectedId,
        hint: Text(
          StringConstants.selectASite,
          overflow: TextOverflow.ellipsis,
          style: StyleConstants.textMuted14w400Style,
        ),
        items:
            selectable
                .map(
                  (site) => DropdownMenuItem<int>(
                    value: site.id,
                    child: Text(
                      site.siteName,
                      overflow: TextOverflow.ellipsis,
                      style: valueStyle,
                    ),
                  ),
                )
                .toList(),
        onChanged: (id) {
          if (id == null) return;
          for (final site in selectable) {
            if (site.id == id) {
              widget.onChanged(site);
              return;
            }
          }
        },
        buttonStyleData: ButtonStyleData(
          height: 48,
          padding: EdgeInsets.zero,
          decoration: BoxDecoration(
            color: ColorConstants.surfaceLight,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        iconStyleData: const IconStyleData(
          icon: Padding(
            padding: EdgeInsets.only(right: 8.0),
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: ColorConstants.primary,
            ),
          ),
          iconSize: 22,
        ),
        dropdownStyleData: DropdownStyleData(
          maxHeight: 200,
          decoration: BoxDecoration(
            color: ColorConstants.white,
            borderRadius: BorderRadius.circular(4),
          ),
          elevation: 4,
          isOverButton: false,
          useSafeArea: true,
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: 14),
        ),
        dropdownSearchData:
            _enableSearch
                ? DropdownSearchData(
                  searchController: _searchController,
                  searchInnerWidgetHeight: 60,
                  searchInnerWidget: Container(
                    height: 60,
                    padding: const EdgeInsets.all(8),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: StringConstants.search,
                        hintStyle: StyleConstants.black14w400Style.copyWith(
                          color: Colors.grey,
                        ),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: const BorderSide(
                            color: ColorConstants.borderLight,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: const BorderSide(
                            color: ColorConstants.primary,
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  searchMatchFn: (item, searchValue) {
                    final query = searchValue.toLowerCase();
                    for (final site in selectable) {
                      if (site.id == item.value) {
                        return site.siteName.toLowerCase().contains(query);
                      }
                    }
                    return false;
                  },
                )
                : null,
        onMenuStateChange: (isOpen) {
          if (!isOpen) _searchController.clear();
        },
        decoration: InputDecoration(
          filled: true,
          fillColor: ColorConstants.surfaceLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 0,
            vertical: 12,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(
              color: ColorConstants.borderLight,
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(
              color: ColorConstants.primary,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}
