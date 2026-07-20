import 'package:flutter/material.dart';
import 'package:storewise/database/database_helper.dart';
import 'package:logging/logging.dart';

class AppLocalizations {
  final Locale locale;
  Map<String, String>? _localizedStrings;
  final _log = Logger('AppLocalizations');

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  Future<bool> load() async {
    _log.info('Loading translations for locale: ${locale.languageCode}');

    try {
      final db = await DatabaseHelper().database;
      final List<Map<String, dynamic>> maps = await db.query(
        'translations',
        columns: ['name', locale.languageCode],
        where: 'ui = ?',
        whereArgs: [1],
      );

      _localizedStrings = {
        for (var map in maps)
          map['name'] as String:
              map[locale.languageCode] as String? ?? map['name'] as String,
      };

      if (_localizedStrings?.isEmpty ?? true) {
        _log.warning(
          'No translations found in database, using fallback translations',
        );
        _localizedStrings = _getFallbackTranslations(locale.languageCode);
      } else {
        _log.info(
          'Successfully loaded ${_localizedStrings?.length} translations',
        );
      }

      return true;
    } catch (e, stackTrace) {
      _log.severe('Error loading translations', e, stackTrace);
      _localizedStrings = _getFallbackTranslations(locale.languageCode);
      return true;
    }
  }

  Map<String, String> _getFallbackTranslations(String languageCode) {
    return {
      'trn_appTitle': 'StoreWise',
      'trn_welcome':
          languageCode == 'de'
              ? 'Willkommen bei StoreWise'
              : languageCode == 'fr'
              ? 'Bienvenue sur StoreWise'
              : languageCode == 'it'
              ? 'Benvenuto su StoreWise'
              : languageCode == 'es'
              ? 'Bienvenido a StoreWise'
              : 'Welcome to StoreWise',
    };
  }

  String translate(String key) {
    if (_localizedStrings == null) {
      _log.severe('Error: Translations not loaded!');
      return key;
    }

    final translation = _localizedStrings![key];
    if (translation == null) {
      _log.warning('No translation found for key: $key');
      return key;
    }

    return translation;
  }

  Future<String?> translateDynamic(String? uuid) async {
    // Return null if uuid is null or empty, allowing UI to fall back to item name
    if (uuid == null || uuid.isEmpty) {
      return null;
    }
    
    try {
      final db = await DatabaseHelper().database;
      // Query all columns so we can access 'name' as fallback
      final List<Map<String, dynamic>> result = await db.query(
        'translations',
        where: 'uuid = ?',
        whereArgs: [uuid],
      );

      if (result.isEmpty) {
        _log.warning('No dynamic translation found for UUID: $uuid');
        // Return null to allow UI to fall back to item name
        return null;
      }

      final translation = result.first[locale.languageCode] as String?;
      
      // If translation exists but is empty or null for this locale, try to get a fallback
      if (translation == null || translation.isEmpty) {
        // Try to get the 'name' field as fallback, or any available language
        final allColumns = result.first;
        final name = allColumns['name'] as String?;
        if (name != null && name.isNotEmpty) {
          return name;
        }
        // Return null to allow UI to fall back to item name
        return null;
      }

      return translation;
    } catch (e, stackTrace) {
      _log.severe('Error loading dynamic translation', e, stackTrace);
      // Return null on error to allow UI to fall back to item name
      return null;
    }
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'de', 'fr', 'it', 'es'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final log = Logger('AppLocalizationsDelegate');
    log.info('Initializing localizations for locale: ${locale.languageCode}');
    AppLocalizations localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
