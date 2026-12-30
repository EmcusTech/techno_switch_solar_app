class AssetConstants {
  AssetConstants._();

  // ── Base directories ──────────────────────────────────────────────
  static const String _svgDir = 'assets/svgs';
  static const String _diagnosticsDir = 'assets/svgs/diagnostics';
  static const String _jsonDir = 'assets/jsons';
  static const String _imageDir = 'assets/images';

  // ── SVGs ──────────────────────────────────────────────────────────
  static const String uploadIcon = '$_svgDir/upload_icon.svg';
  static const String winUploadIcon = '$_svgDir/win_upload_icon.svg';
  static const String winDownloadIcon = '$_svgDir/win_download_icon.svg';
  static const String winFullScreenIcon = '$_svgDir/win_full_screen_icon.svg';
  static const String dropDownRedIcon = '$_svgDir/drop_down_red_icon.svg';
  static const String background1 = '$_svgDir/background_1.svg';
  static const String background2 = '$_svgDir/background_2.svg';
  static const String background3 = '$_svgDir/background_3.svg';
  static const String tsSortIcon = '$_svgDir/ts_sort_icon.svg';
  static const String tsSortUpArrow = '$_svgDir/sort_up_arrow_icon.svg';
  static const String tsSortUpDown = '$_svgDir/sort_down_arrow_icon.svg';
  static const String tsFilterIcon = '$_svgDir/ts_filter_icon.svg';
  static const String firmwareUpgradeIcon =
      '$_svgDir/firmware_upgrade_icon.png';
  static const String mainPanelFirmwareIcon =
      '$_svgDir/main_panel_firmware_icon.svg';
  static const String bleChipFirmwareIcon =
      '$_svgDir/ble_chip_firmware_icon.svg';
  static const String binFolderIcon = '$_svgDir/bin_folder_icon.svg';
  static const String firmwareDetailsIcon =
      '$_svgDir/firmware_details_icon.png';
  static const String validBinFileIcon = '$_svgDir/valid_bin_file_icon.svg';
  static const String invalidBinFileIcon = '$_svgDir/invalid_bin_file_icon.svg';
  static const String deleteLogIcon = '$_svgDir/delete_log_icon.svg';
  static const String viewLogIcon = '$_svgDir/view_log_icon.svg';
  static const String noLogsImage = '$_svgDir/no_logs_image.png';
  static const String sndRelayPatternIcon =
      '$_svgDir/snd_relay_pattern_icon.svg';
  static const String liveLogsIcon = '$_svgDir/live_logs_icon.svg';
  static const String dateTimeIconSvg = '$_svgDir/date_time_icon.svg';
  static const String engModeIconSvg = '$_svgDir/eng_mode_icon.svg';
  static const String confirmDeleteIcon = '$_svgDir/confirm_delete_icon.svg';
  static const String engModeTestCardIcon =
      '$_svgDir/eng_mode_test_card_icon.svg';
  static const String engModeRestartCardIcon =
      '$_svgDir/eng_mode_restart_card_icon.svg';
  static const String engModeDefaultCardIcon =
      '$_svgDir/eng_mode_default_card_icon.svg';
  static const String engModeDefaultMainIcon =
      '$_svgDir/eng_mode_default_main_icon.svg';
  static const String engModeDefaultAllWarningIcon =
      '$_svgDir/eng_mode_default_all_warning_icon.svg';
  static const String engModeDefaultAllFailedIcon =
      '$_svgDir/eng_mode_default_all_failed_icon.svg';
  static const String engModeDefaultAllSuccessIcon =
      '$_svgDir/eng_mode_default_all_success_icon.svg';
  static const String engModeClearCardIcon =
      '$_svgDir/eng_mode_clear_card_icon.svg';
  static const String engModeArrowCardIcon =
      '$_svgDir/eng_mode_arrow_card_icon.svg';
  static const String engModeLedTestIcon =
      '$_svgDir/eng_mode_led_test_icon.svg';
  static const String engModeKeypadTestIcon =
      '$_svgDir/eng_mode_keypad_test_icon.svg';
  static const String engModeBuzzerTestIcon =
      '$_svgDir/eng_mode_buzzer_test_icon.svg';
  static const String engModeRelayTestIcon =
      '$_svgDir/eng_mode_relay_test_icon.svg';
  static const String engModeSounderTestIcon =
      '$_svgDir/eng_mode_sounder_test_icon.svg';
  static const String diagnosticZonesIcon =
      '$_svgDir/diagnostic_zones_icon.svg';
  static const String diagnosticSoundersIcon =
      '$_svgDir/diagnostic_sounders_icon.svg';
  static const String diagnosticExtOutIcon =
      '$_svgDir/diagnostic_ext_out_icon.svg';
  static const String diagnosticPowerIcon =
      '$_svgDir/diagnostic_power_icon.svg';
  static const String diagnosticOthersIcon =
      '$_svgDir/diagnostic_others_icon.svg';
  static const String engModeLedTestPanelIcon =
      '$_svgDir/eng_mode_led_test_panel_icon.svg';
  static const String engModeTestStartIcon =
      '$_svgDir/eng_mode_test_start_icon.svg';
  static const String engModeLedTestTestingIcon =
      '$_svgDir/eng_mode_led_test_testing_icon.svg';
  static const String engModeRetestIcon = '$_svgDir/eng_mode_retest_icon.svg';
  static const String engModeKeypadTestSilenceBuzzerIcon =
      '$_svgDir/eng_mode_keypad_test_silence_buzzer_icon.svg';
  static const String engModeKeypadTestSilenceAlarmIcon =
      '$_svgDir/eng_mode_keypad_test_silence_alarm_icon.svg';
  static const String engModeKeypadTestSoundAlarmIcon =
      '$_svgDir/eng_mode_keypad_test_sound_alarm_icon.svg';
  static const String engModeKeypadTestDisableIcon =
      '$_svgDir/eng_mode_keypad_test_disable_icon.svg';
  static const String engModeKeypadTestTestIcon =
      '$_svgDir/eng_mode_keypad_test_test_icon.svg';
  static const String engModeKeypadTestScrollIcon =
      '$_svgDir/eng_mode_keypad_test_scroll_icon.svg';
  static const String engModeKeypadTestExtOutIcon =
      '$_svgDir/eng_mode_keypad_test_ext_out_icon.svg';
  static const String engModeLedTestPanelInactive =
      '$_svgDir/eng_mode_led_test_panel_inactive.png';
  static const String engModeBuzzerTestPassedIcon =
      '$_svgDir/eng_mode_buzzer_test_passed_icon.svg';
  static const String engModeBuzzerTestFailedIcon =
      '$_svgDir/eng_mode_buzzer_test_failed_icon.svg';
  static const String engModeLedTestPanelActive =
      '$_svgDir/eng_mode_led_test_panel_active.png';
  static const String engModeKeypadTestPanelIcon =
      '$_svgDir/eng_mode_keypad_test_panel_icon.png';
  static const String engModeBuzzerTestMainIcon =
      '$_svgDir/eng_mode_buzzer_test_main_icon.svg';
  static const String engModeRelayTestMainIcon =
      '$_svgDir/eng_mode_relay_test_main_icon.svg';
  static const String engModeWarningIcon = '$_svgDir/eng_mode_warning_icon.svg';
  static const String engModeSounderTestMainIcon =
      '$_svgDir/eng_mode_sounder_test_main_icon.svg';
  static const String engModeRestartPanelBaseIcon =
      '$_svgDir/eng_mode_restart_panel_base_icon.svg';
  static const String engModeRestartPanelFailedIcon =
      '$_svgDir/eng_mode_restart_panel_failed_icon.svg';
  static const String engModeRestartPanelSuccessIcon =
      '$_svgDir/eng_mode_restart_panel_success_icon.svg';
  static const String engModeSounderTestObservationIcon =
      '$_svgDir/eng_mode_sounder_test_observation_icon.svg';
  static const String engModeDefaultAllBaseIcon =
      '$_svgDir/eng_mode_default_all_base_icon.svg';
  static const String engModeClearEventsBaseIcon =
      '$_svgDir/eng_mode_clear_events_base_icon.svg';
  static const String engModeClearEventsFailedIcon =
      '$_svgDir/eng_mode_clear_events_failed_icon.svg';
  static const String engModeClearEventsSuccessIcon =
      '$_svgDir/eng_mode_clear_events_success_icon.svg';
  static const String engModeCheckIcon = '$_svgDir/eng_mode_check_icon.svg';
  static const String splashscreenBackground1 =
      '$_svgDir/splashscreen_background_1.svg';
  static const String splashscreenBackground2 =
      '$_svgDir/splashscreen_background_2.svg';
  static const String engModeBgIcon = '$_svgDir/eng_mode_bg_icon.svg';
  static const String logo = '$_svgDir/logo.svg';
  static const String zapIcon = '$_svgDir/zap_icon.svg';
  static const String bottomsheetLogo = '$_svgDir/bottomsheet_logo.svg';
  static const String logReportWatermark = '$_svgDir/log_report_watermark.svg';
  static const String panelIcon = '$_svgDir/panel_icon.svg';
  static const String arrowRightColoredIcon =
      '$_svgDir/arrow_right_colored_icon.svg';
  static const String arrowBackIcon = '$_svgDir/arrow_back_icon.svg';
  static const String settingsIcon = '$_svgDir/settings_icon.svg';
  static const String settingIcon = '$_svgDir/setting_icon.svg';
  static const String clearIcon = '$_svgDir/clear_icon.svg';
  static const String shareIcon = '$_svgDir/share_icon.svg';
  static const String shareIconRed = '$_svgDir/share_icon_red.svg';
  static const String filterIcon = '$_svgDir/filter_icon.svg';
  static const String calendarIcon = '$_svgDir/calendar_icon.svg';
  static const String listDeselectedIcon = '$_svgDir/list_deselected_icon.svg';
  static const String tableDeselectedIcon =
      '$_svgDir/table_deselected_icon.svg';
  static const String addCircleIcon = '$_svgDir/add_circle_icon.svg';
  static const String winFolderIcon = '$_svgDir/win_folder_icon.svg';
  static const String winPanelIcon = '$_svgDir/win_panel_icon.svg';
  static const String winPanelInnerIcon = '$_svgDir/win_panel_inner_icon.svg';
  static const String winSidePanelCloseIcon =
      '$_svgDir/win_side_panel_close_icon.svg';
  static const String winHomeicon = '$_svgDir/win_home_icon.svg';
  static const String winRightArrowIcon = '$_svgDir/win_right_arrow_icon.svg';
  static const String editIcon = '$_svgDir/edit_icon.svg';
  static const String homeIcon = '$_svgDir/home_icon.svg';
  static const String helpIcon = '$_svgDir/help_icon.svg';
  static const String newProjectIcon = '$_svgDir/new_project_icon.svg';
  static const String openProjectIcon = '$_svgDir/open_project_icon.svg';
  static const String maintenanceIcon = '$_svgDir/maintenance_icon.svg';
  static const String retrieveLogIcon = '$_svgDir/retrieve_log_icon.svg';
  static const String checkCircleIcon = '$_svgDir/check_circle_icon.svg';
  static const String panelTypeIcon1 = '$_svgDir/panel_type_icon_1.svg';
  static const String panelTypeIcon2 = '$_svgDir/panel_type_icon_2.svg';
  static const String panelTypeIcon3 = '$_svgDir/panel_type_icon_3.svg';
  static const String panelTypeIcon4 = '$_svgDir/panel_type_icon_4.svg';
  static const String batteryTestIcon = '$_svgDir/battery_test_icon.svg';
  static const String solarPanelTestIcon = '$_svgDir/solar_panel_test_icon.svg';
  static const String inverterTestIcon = '$_svgDir/inverter_test_icon.svg';
  static const String systemTestIcon = '$_svgDir/system_test_icon.svg';
  static const String dashboardIcon = '$_svgDir/dashboard_icon.svg';
  static const String testModeIcon = '$_svgDir/test_mode_icon.svg';
  static const String logHistoryIcon = '$_svgDir/log_history_icon.svg';
  static const String peripheralRelayIcon =
      '$_svgDir/peripheral_relay_icon.svg';
  static const String peripheralInputIcon =
      '$_svgDir/peripheral_input_icon.svg';
  static const String peripheralZonesIcon =
      '$_svgDir/peripheral_zones_icon.svg';
  static const String peripheralSounderIcon =
      '$_svgDir/peripheral_sounder_icon.svg';
  static const String peripheralProgHoldIcon =
      '$_svgDir/peripheral_prog_hold_icon.svg';
  static const String peripheralAuxIcon = '$_svgDir/peripheral_aux_icon.svg';
  static const String peripheralLBusIcon = '$_svgDir/peripheral_l_bus_icon.svg';
  static const String peripheralExtOutIcon =
      '$_svgDir/peripheral_ext_out_icon.svg';
  static const String panelActionEventLogIcon =
      '$_svgDir/panel_action_event_log_icon.svg';
  static const String firmwareIcon = '$_svgDir/firmware_icon.svg';
  static const String panelActionServiceDueIcon =
      '$_svgDir/panel_action_service_due_icon.svg';
  static const String panelActionAccessCodeIcon =
      '$_svgDir/panel_action_access_code_icon.svg';
  static const String panelActionPanelInfoIcon =
      '$_svgDir/panel_action_panel_info_icon.svg';
  static const String panelActionGeneralModuleIcon =
      '$_svgDir/panel_action_general_module_icon.svg';
  static const String diagnosticIcon = '$_svgDir/diagnostic_icon.svg';
  static const String walkTestIcon = '$_svgDir/walk_test_icon.svg';
  static const String panelActionConfigLogIcon =
      '$_svgDir/panel_action_config_log_icon.svg';
  static const String lockIcon = '$_svgDir/lock_icon.svg';
  static const String lockIconWhiteSvg = '$_svgDir/lock_icon_white_svg.svg';
  static const String keypadDeleteIcon = '$_svgDir/keypad_delete_icon.svg';
  static const String keypadClearIcon = '$_svgDir/keypad_clear_icon.svg';
  static const String locationIcon = '$_svgDir/location_icon.svg';
  static const String deleteIcon = '$_svgDir/delete_icon.svg';
  static const String siteCalenderIcon = '$_svgDir/site_calender_icon.svg';
  static const String detailsIcon = '$_svgDir/details_icon.svg';

  // ── Diagnostics SVGs ──────────────────────────────────────────────
  static const String diagnosticsOtherCritical =
      '$_diagnosticsDir/other_crticial_icon.svg';
  static const String diagnosticsNormal =
      '$_diagnosticsDir/diagnostics_normal_icon.svg';
  static const String diagnosticsHigh =
      '$_diagnosticsDir/diagnostics_high_icon.svg';
  static const String diagnosticsCritical =
      '$_diagnosticsDir/diagnostics_critical_icon.svg';
  static const String diagnosticsDropdown =
      '$_diagnosticsDir/diagnostics_dropdown_icon.svg';

  static String diagnosticSectionIcon(String prefix, String suffix) =>
      '$_diagnosticsDir/${prefix}_${suffix}_icon.svg';

  // ── Lottie JSONs ──────────────────────────────────────────────────
  static const String bleConnectingJson = '$_jsonDir/ble_connecting.json';
  static const String fetchingLogJson = '$_jsonDir/fetching_log.json';
  static const String firmwareUpgradeJson = '$_jsonDir/firmware_upgrade.json';
  static const String firmwareUpgradeSuccessJson =
      '$_jsonDir/firmware_upgrade_success.json';
  static const String firmwareUpgradeFailedJson =
      '$_jsonDir/firmware_upgrade_failed.json';

  // ── Images ────────────────────────────────────────────────────────
  static const String fullLogo = '$_imageDir/full_logo.png';
  static const String panelIconImage = '$_imageDir/panel_icon.png';
  static const String windowsScanBackground = '$_imageDir/win_scan_bg.png';
}
