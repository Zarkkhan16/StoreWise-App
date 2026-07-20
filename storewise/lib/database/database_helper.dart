import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:logging/logging.dart';
import '../models/loc_categories_model.dart';
import '../models/items_model.dart';
import '../models/item_categories_model.dart';
import '../models/loc_attr_matching_model.dart';
import '../models/loc_attributes_model.dart';
import '../models/locations_model.dart';
import '../models/translations_model.dart';
import 'db_translations.dart';
import 'db_units.dart';
import 'db_loc_categories.dart';
import 'db_loc_attributes.dart';
import 'db_loc_attr_matching.dart';
import 'db_locations.dart';
import 'db_items.dart';
import 'db_users.dart';
import 'db_item_categories.dart';
import 'db_loc_specs.dart';
import 'db_loc_spec_values.dart';
import 'db_sync_meta.dart';
import 'sync_operations.dart';
import '../models/units_model.dart';
import '../models/loc_specs_model.dart';
import '../models/loc_spec_values_model.dart';

class DatabaseHelper with SyncOperations {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  static Database? _database;
  static Completer<Database>? _initializationCompleter;
  static bool _isInitializing = false;
  final _log = Logger('DatabaseHelper');

  // Create an instance of Uuid
  // final Uuid uuid = Uuid();

  DatabaseHelper._internal();

  Future<Database> get database async {
    // Return existing database if available
    if (_database != null) return _database!;

    // Check if initialization is already in progress
    Completer<Database>? completer = _initializationCompleter;
    if (completer != null) {
      // Initialization is in progress, wait for it
      _log.info('Database initialization in progress, waiting...');
      try {
        return await completer.future;
      } catch (e) {
        // If initialization failed, reset and retry
        _log.warning('Previous initialization failed, retrying...');
        _initializationCompleter = null;
        _isInitializing = false;
        // Fall through to retry initialization
      }
    }

    // Check if another call is already initializing (race condition protection)
    if (_isInitializing) {
      // Wait a bit for the completer to be created
      int attempts = 0;
      while (_initializationCompleter == null && attempts < 100) {
        await Future.delayed(const Duration(milliseconds: 10));
        attempts++;
        if (_database != null) return _database!;
      }
      completer = _initializationCompleter;
      if (completer != null) {
        return await completer.future;
      }
      // If still no completer after waiting, something went wrong
      _isInitializing = false;
    }

    // We're the first one, start initialization
    _isInitializing = true;
    completer = Completer<Database>();
    _initializationCompleter = completer;

    try {
      _log.info('Starting database initialization...');
      _database = await _initDatabase();
      _log.info('Database initialization completed successfully');
      completer.complete(_database!);
      return _database!;
    } catch (e, stackTrace) {
      _log.severe('Error during database initialization', e, stackTrace);
      completer.completeError(e, stackTrace);
      _initializationCompleter = null; // Reset on error so we can retry
      rethrow;
    } finally {
      _isInitializing = false;
    }
  }

  Future<Database> _initDatabase() async {
    _log.info('Getting database path...');
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'storewise.db');
    _log.info('Database path: $path');

    return await openDatabase(
      path,
      version: 15,
      onCreate: (Database db, int version) async {
        // Set UTF-8 encoding
        await db.execute('PRAGMA encoding = "UTF-8";');
        await _onCreate(db, version);
      },
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    _log.info('Creating database tables...');
    try {
      // Create tables in order of dependencies
      await DBTranslations.createTable(db);
      await DBUnits.createTable(db);
      await DBLocCategories.createTable(db);
      await DBLocAttributes.createTable(db);
      await DBLocAttrMatching.createTable(db);
      await DBLocations.createTable(db);
      await DBItemCategories.createTable(db);
      await DBItems.createTable(db);
      await DBUsers.createTable(db);
      await DBLocSpecs.createTable(db);
      await DBLocSpecValues.createTable(db);
      await DBSyncMeta.createTable(db);

      _log.info('Initializing system data...');

      // Initialize system data in order of dependencies
      _log.info('Initializing translations...');
      final translations = TranslationsModel();
      await translations.initializeSystemData(db);

      _log.info('Initializing units...');
      final units = UnitsModel();
      await units.initializeSystemData(db);

      _log.info('Initializing location categories...');
      final locCategoriesModel = LocationCategoriesModel();
      await locCategoriesModel.initializeSystemData(db);

      _log.info('Initializing location attributes...');
      final locAttributesModel = LocationAttributesModel();
      await locAttributesModel.initializeSystemData(db);

      _log.info('Initializing locations...');
      final locationsModel = LocationsModel();
      await locationsModel.initializeSystemData(db);

      _log.info('Initializing location attribute matching...');
      final locAttrMatchingModel = LocAttrMatchingModel();
      await locAttrMatchingModel.initializeSystemData(db);

      _log.info('Initializing item categories...');
      final itemCategoriesModel = ItemCategoriesModel();
      await itemCategoriesModel.initializeSystemData(db);

      _log.info('Initializing items...');
      final itemsModel = ItemsModel();
      await itemsModel.initializeSystemData(db);

      // No system data for loc_specs / loc_spec_values
      final locSpecsModel = LocSpecsModel();
      await locSpecsModel.initializeSystemData(db);
      final locSpecValuesModel = LocSpecValuesModel();
      await locSpecValuesModel.initializeSystemData(db);

      _log.info('Database initialization completed successfully.');
    } catch (e, stackTrace) {
      _log.severe('Error during database initialization', e, stackTrace);
      rethrow;
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      _log.info('Upgrading database from version $oldVersion to $newVersion');

      final tables = [
        'translations',
        'units',
        'loc_categories',
        'loc_attributes',
        'loc_attr_matching',
        'locations',
        'items',
        'users',
        'item_categories',
      ];

      for (final table in tables) {
        _log.info('Adding sync fields to $table');
        await addSyncFieldsToTable(db, table);
      }
    }

    if (oldVersion < 3) {
      _log.info('Upgrading database to version 3 - adding new translations');
      // Initialize new translations added in version 3
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }

    if (oldVersion < 4) {
      _log.info(
        'Upgrading database to version 4 - adding loc_specs and loc_spec_values',
      );
      await DBLocSpecs.createTable(db);
      await DBLocSpecValues.createTable(db);
    }

    if (oldVersion < 5) {
      _log.info(
        'Upgrading database to version 5 - skipped (handled in initializeSystemData)',
      );
    }

    if (oldVersion < 6) {
      _log.info(
        'Upgrading database to version 6 - skipped (handled in initializeSystemData)',
      );
    }

    if (oldVersion < 7) {
      _log.info(
        'Upgrading database to version 7 - skipped (handled in initializeSystemData)',
      );
    }

    if (oldVersion < 8) {
      _log.info('Upgrading database to version 8 - add plural unit translations');
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }

    if (oldVersion < 9) {
      _log.info('Upgrading database to version 9 - add coach mark translations');
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }
    if (oldVersion < 10) {
      _log.info('Upgrading database to version 10 - add swipe coach mark text');
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }
    if (oldVersion < 11) {
      _log.info('Upgrading database to version 11 - add scan camera hint text');
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }

    if (oldVersion < 12) {
      _log.info('Upgrading database to version 12 - add MHD scan dialog translations');
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }

    if (oldVersion < 13) {
      _log.info('Upgrading database to version 13 - add settings/transfer/debug translations');
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }

    if (oldVersion < 14) {
      _log.info('Upgrading database to version 14 - add drive debug button translation');
      final translationsModel = TranslationsModel();
      await translationsModel.initializeSystemData(db);
    }

    if (oldVersion < 15) {
      _log.info(
        'Upgrading database to version 15 - restore system suggestion items (idempotent)',
      );
      final itemsModel = ItemsModel();
      await itemsModel.initializeSystemData(db);
    }
  }

  Future<String> exportDatabase() async {
    final db = await database;
    final List<Map<String, dynamic>> tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT IN ('android_metadata', 'sqlite_sequence')",
    );

    List<String> statements = [];
    statements.add('BEGIN TRANSACTION;');

    // Drop existing tables
    for (var table in tables) {
      statements.add('DROP TABLE IF EXISTS ${table['name']};');
    }

    // Get all table structures and data
    for (var table in tables) {
      final tableName = table['name'] as String;

      // Get table creation SQL
      final List<Map<String, dynamic>> tableInfo = await db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE type='table' AND name=?",
        [tableName],
      );
      final createTableSql = tableInfo.first['sql'] as String;
      statements.add('$createTableSql;');

      // Get all data from the table
      final List<Map<String, dynamic>> rows = await db.query(tableName);
      for (var row in rows) {
        final columns = row.keys.join(', ');
        final values = row.values
            .map((value) {
              if (value == null) return 'NULL';
              if (value is String) {
                // Properly escape single quotes and wrap in single quotes
                return "'${value.replaceAll("'", "''")}'";
              }
              if (value is bool) {
                return value ? '1' : '0';
              }
              return value.toString();
            })
            .join(', ');
        statements.add('INSERT INTO $tableName ($columns) VALUES ($values);');
      }
    }

    statements.add('COMMIT;');

    // Join all statements with newlines for better readability
    return statements.join('\n');
  }

  Future<void> importDatabase(String sqlDump) async {
    final db = await database;

    try {
      await db.transaction((txn) async {
        // First, drop all existing tables
        final tables = await txn.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT IN ('android_metadata', 'sqlite_sequence')",
        );
        for (var table in tables) {
          await txn.execute('DROP TABLE IF EXISTS ${table['name']};');
        }

        // Split the dump into individual statements
        List<String> statements = [];
        String currentStatement = '';
        bool inString = false;
        String stringChar = '';
        bool inComment = false;
        bool inLineComment = false;

        for (int i = 0; i < sqlDump.length; i++) {
          String char = sqlDump[i];
          String nextChar = i < sqlDump.length - 1 ? sqlDump[i + 1] : '';

          // Handle comments
          if (!inString) {
            if (char == '-' && nextChar == '-') {
              inLineComment = true;
              i++; // Skip next character
              continue;
            } else if (char == '/' && nextChar == '*') {
              inComment = true;
              i++; // Skip next character
              continue;
            }
          }

          // Handle end of line comment
          if (inLineComment && char == '\n') {
            inLineComment = false;
            continue;
          }

          // Handle end of block comment
          if (inComment && char == '*' && nextChar == '/') {
            inComment = false;
            i++; // Skip next character
            continue;
          }

          // Skip if in comment
          if (inComment || inLineComment) {
            continue;
          }

          // Handle string literals
          if ((char == "'" || char == '"') &&
              (i == 0 || sqlDump[i - 1] != '\\')) {
            if (!inString) {
              inString = true;
              stringChar = char;
            } else if (stringChar == char) {
              inString = false;
            }
          }

          // Only split on semicolons that are not inside strings
          if (char == ';' && !inString) {
            if (currentStatement.trim().isNotEmpty) {
              statements.add(currentStatement.trim());
              currentStatement = '';
            }
          } else {
            currentStatement += char;
          }
        }

        // Add the last statement if it exists
        if (currentStatement.trim().isNotEmpty) {
          statements.add(currentStatement.trim());
        }

        // Execute each statement
        for (var statement in statements) {
          // Skip transaction control statements as we're already in a transaction
          if (statement.trim().toUpperCase().startsWith('BEGIN')) continue;
          if (statement.trim().toUpperCase() == 'COMMIT') continue;

          // Execute the statement
          try {
            await txn.execute(statement);
          } catch (e) {
            rethrow;
          }
        }
      });
    } catch (e) {
      throw Exception('Failed to import database: $e');
    }
  }

  Future<void> updateImagePaths([List<String>? filenames]) async {
    _log.info('Updating image paths in database');
    final db = await database;

    if (filenames != null && filenames.isNotEmpty) {
      // Update specific filenames
      for (final filename in filenames) {
        // Store only the filename in the database
        await db.update(
          'items',
          {'image_path': filename},
          where: 'image_path = ? OR image_path LIKE ?',
          whereArgs: [filename, '%$filename'],
        );
        _log.info('Updated image path for filename: $filename');
      }
    } else {
      // Get all items with non-null image paths
      final List<Map<String, dynamic>> items = await db.query(
        'items',
        where: 'image_path IS NOT NULL',
      );

      for (final item in items) {
        final String? imagePath = item['image_path'] as String?;
        if (imagePath == null) continue;

        // Skip system images (starting with 'assets/')
        if (imagePath.startsWith('assets/')) {
          continue;
        }

        // For user images, store only the filename
        final String fileName = imagePath.split('/').last;

        // Update the image path in the database
        await db.update(
          'items',
          {'image_path': fileName},
          where: 'uuid = ?',
          whereArgs: [item['uuid']],
        );
        _log.info('Updated image path for item ${item['uuid']}: $fileName');
      }
    }
    _log.info('Image path update completed');
  }
}
