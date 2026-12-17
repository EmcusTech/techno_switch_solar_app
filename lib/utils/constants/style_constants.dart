import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';

abstract final class StyleConstants {
  StyleConstants._();

  // 8px
  static TextStyle get textDark8boldStyle => GoogleFonts.inter(
    fontSize: 8.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.textDark,
  );

  static TextStyle get textDark14boldStyle => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.textDark,
  );

  // 10px
  static TextStyle get textSecondary10w500Style => GoogleFonts.inter(
    fontSize: 10.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textSecondary,
  );

  static TextStyle get black10w500Style => GoogleFonts.inter(
    fontSize: 10.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.black,
  );
  static TextStyle get black10w600Style => GoogleFonts.inter(
    fontSize: 10.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  // 11px
  static TextStyle get blueGray11w500Style => GoogleFonts.inter(
    fontSize: 11.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.blueGray,
  );
  static TextStyle get success11w500Style => GoogleFonts.inter(
    fontSize: 11.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.success,
  );
  static TextStyle get textBodyDark11w600Style => GoogleFonts.inter(
    fontSize: 11.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textDark11w400Style => GoogleFonts.inter(
    fontSize: 11.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textDark,
  );
  static TextStyle get textMuted11w400Style => GoogleFonts.inter(
    fontSize: 11.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textMuted,
  );

  static TextStyle get black11w600Style => GoogleFonts.inter(
    fontSize: 11.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  // 12px
  static TextStyle get primary12w500Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.primary,
  );
  static TextStyle get primary12w600Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.primary,
  );
  static TextStyle get textDarkGray12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textDarkGray,
  );
  static TextStyle get textMediumGray12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textMediumGray,
  );
  static TextStyle get textMuted12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textMuted,
  );
  static TextStyle get textNeutral12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textNeutral,
  );
  static TextStyle get textSecondary12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textSecondary,
  );
  static TextStyle get white12w600Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.white,
  );
  static TextStyle get white18w400Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.white,
  );

  static TextStyle get black14boldStyle => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.black,
  );

  static TextStyle get black12boldStyle => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.black,
  );
  static TextStyle get black12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.black,
  );
  static TextStyle get black12w500Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.black,
  );
  static TextStyle get black12w600Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  static TextStyle get divider12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.divider,
  );
  static TextStyle get primary12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.primary,
  );
  // 13px
  static TextStyle get criticalRed13w400Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.criticalRed,
  );
  static TextStyle get divider13w400Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.divider,
  );
  static TextStyle get primary13w600Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.primary,
  );
  static TextStyle get textBodyDark13w500Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textDark13w400Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDark13w600Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textDark,
  );
  static TextStyle get textMediumGray13w700Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textMediumGray,
  );
  static TextStyle get textMuted13w400Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textMuted,
  );
  static TextStyle get textSecondary13boldStyle => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.textSecondary,
  );
  static TextStyle get textSecondary13w600Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textSecondary,
  );
  static TextStyle get textSubtle13w500Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textSubtle,
  );
  static TextStyle get white13w700Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.white,
  );

  static TextStyle get black13w400Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.black,
  );
  static TextStyle get black13w500Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.black,
  );
  static TextStyle get black13w600Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  static TextStyle get textSecondary13w400Style => GoogleFonts.inter(
    fontSize: 13.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textSecondary,
  );
  // 14px
  static TextStyle get black14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.black,
  );
  static TextStyle get blackMaterial14w700Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.blackMaterial,
  );
  static TextStyle get colorFf1565C014w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.colorFf1565C0,
  );
  static TextStyle get labelText14boldStyle => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.labelText,
  );
  static TextStyle get labelText14w700Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.labelText,
  );
  static TextStyle get primary14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.primary,
  );
  static TextStyle get primary14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.primary,
  );
  static TextStyle get primary14w600Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.primary,
  );
  static TextStyle get success14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.success,
  );
  static TextStyle get successDark14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.successDark,
  );
  static TextStyle get textBodyDark14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textBodyDark14w600Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textBodyDark14w700Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textBodyDark,
  );

  static TextStyle get textDark12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textDark,
  );

  static TextStyle get textDark14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textDark,
  );

  static TextStyle get textDark16w800Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w800,
    color: ColorConstants.textDark,
  );

  static TextStyle get textDark14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDark14w600Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDark14w700Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDisabled14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textDisabled,
  );
  static TextStyle get textDisabled14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textDisabled,
  );
  static TextStyle get textGray14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textGray,
  );
  static TextStyle get textGray14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textGray,
  );
  static TextStyle get textGray14w600Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textGray,
  );
  static TextStyle get textHeading14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textHeading,
  );
  static TextStyle get textMuted14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textMuted,
  );
  static TextStyle get textMuted14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textMuted,
  );
  static TextStyle get textMuted14w700Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textMuted,
  );
  static TextStyle get textPlaceholder14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textPlaceholder,
  );
  static TextStyle get textSecondary14w400Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textSecondary,
  );
  static TextStyle get textSecondary14w600Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textSecondary,
  );
  static TextStyle get white12w400Style => GoogleFonts.inter(
    fontSize: 12.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.white,
  );
  static TextStyle get white14boldStyle => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.white,
  );
  static TextStyle get white14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.white,
  );
  static TextStyle get white14w600Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.white,
  );
  static TextStyle get white14w700Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.white,
  );

  static TextStyle get black14w500Style => GoogleFonts.inter(
    fontSize: 14.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.black,
  );
  // 15px
  static TextStyle get textDark15w600Style => GoogleFonts.inter(
    fontSize: 15.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textDark,
  );
  static TextStyle get white15w600Style => GoogleFonts.inter(
    fontSize: 15.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.white,
  );

  static TextStyle get black15w600Style => GoogleFonts.inter(
    fontSize: 15.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  static TextStyle get black15w700Style => GoogleFonts.inter(
    fontSize: 15.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.black,
  );
  // 16px
  static TextStyle get black16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  static TextStyle get siteTextColor16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.siteTextColor,
  );
  static TextStyle get siteTextColor216w400Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.siteTextColor2,
  );

  static TextStyle get blueGray16w500Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.blueGray,
  );
  static TextStyle get labelText16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.labelText,
  );
  static TextStyle get primary16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.primary,
  );

  static TextStyle get primary18w700Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.primary,
  );
  static TextStyle get primaryBlue16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.primaryBlue,
  );
  static TextStyle get textBodyDark16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textBodyDark16w700Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textDark16w500Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDark16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDark16w700Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textDark,
  );
  static TextStyle get textGray16w400Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.textGray,
  );
  static TextStyle get textGray16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textGray,
  );
  static TextStyle get textHeading16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textHeading,
  );
  static TextStyle get white16w600Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.white,
  );

  static TextStyle get white22w600Style => GoogleFonts.inter(
    fontSize: 22.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.white,
  );
  static TextStyle get white16w700Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.white,
  );

  static TextStyle get black16w400Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.black,
  );
  static TextStyle get black16w500Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.black,
  );
  static TextStyle get black16w700Style => GoogleFonts.inter(
    fontSize: 16.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.black,
  );
  // 18px
  static TextStyle get textBodyDark18w600Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textBodyDark18w700Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textBodyDark18w800Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w800,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textDark18w600Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDark18w700Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textDark,
  );
  static TextStyle get textGray18w600Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textGray,
  );

  static TextStyle get black18w700Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.black,
  );
  static TextStyle get black18w600Style => GoogleFonts.inter(
    fontSize: 18.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  // 20px
  static TextStyle get textBodyDark20boldStyle => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.bold,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get textBodyDark20w700Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get black20w700Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.black,
  );
  static TextStyle get white20w400Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w400,
    color: ColorConstants.white,
  );
  static TextStyle get white20w500Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.white,
  );
  static TextStyle get white20w700Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.white,
  );
  static TextStyle get textDark20w700Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textDark,
  );

  static TextStyle get primary20w700Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.primary,
  );
  static TextStyle get textMuted20w600Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textMuted,
  );

  static TextStyle get black20w600Style => GoogleFonts.inter(
    fontSize: 20.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.black,
  );
  // 22px
  static TextStyle get textDark22w700Style => GoogleFonts.inter(
    fontSize: 22.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textDark,
  );

  // 24px
  static TextStyle get borderLight24w600Style => GoogleFonts.inter(
    fontSize: 24.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.borderLight,
  );
  static TextStyle get primary24w600Style => GoogleFonts.inter(
    fontSize: 24.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.primary,
  );
  static TextStyle get primary24w700Style => GoogleFonts.inter(
    fontSize: 24.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.primary,
  );
  static TextStyle get success24w600Style => GoogleFonts.inter(
    fontSize: 24.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.success,
  );
  static TextStyle get textDark24w600Style => GoogleFonts.inter(
    fontSize: 24.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textDark,
  );
  static TextStyle get textDark24w700Style => GoogleFonts.inter(
    fontSize: 24.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textDark,
  );
  static TextStyle get textMuted24w600Style => GoogleFonts.inter(
    fontSize: 24.r,
    fontWeight: FontWeight.w600,
    color: ColorConstants.textMuted,
  );

  // 25px
  static TextStyle get textDark25w500Style => GoogleFonts.inter(
    fontSize: 25.r,
    fontWeight: FontWeight.w500,
    color: ColorConstants.textDark,
  );

  // 32px
  static TextStyle get textBodyDark32w700Style => GoogleFonts.inter(
    fontSize: 32.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.textBodyDark,
  );
  static TextStyle get black32w700Style => GoogleFonts.inter(
    fontSize: 32.r,
    fontWeight: FontWeight.w700,
    color: ColorConstants.black,
  );
}
