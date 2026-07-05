// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Kitchen';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get pushNotifications => 'Push Notifications';

  @override
  String get weeklyAnalysisError =>
      'Detailed analysis is only available in Weekly view';
}
