import 'package:sqflite/sqflite.dart';
import '../database/db_translations.dart';

class Translation {
  final String uuid;
  final String name;
  final bool ui;
  final String en;
  final String de;
  final String fr;
  final String it;
  final String es;
  final String original;
  final bool isSystem;

  Translation({
    required this.uuid,
    required this.name,
    required this.ui,
    required this.en,
    required this.de,
    required this.fr,
    required this.it,
    required this.es,
    required this.original,
    required this.isSystem,
  });

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'name': name,
      'ui': ui ? 1 : 0,
      'en': en,
      'de': de,
      'fr': fr,
      'it': it,
      'es': es,
      'original': original,
      'is_system': isSystem ? 1 : 0,
    };
  }

  factory Translation.fromMap(Map<String, dynamic> map) {
    return Translation(
      uuid: map['uuid'],
      name: map['name'],
      ui: map['ui'] == 1,
      en: map['en'],
      de: map['de'],
      fr: map['fr'],
      it: map['it'],
      es: map['es'],
      original: map['original'],
      isSystem: map['is_system'] == 1,
    );
  }
}

class TranslationsModel {
  final _dbTranslations = DBTranslations();

  Future<void> insertTranslation(
    String uuid,
    String name,
    bool isUi,
    String en,
    String de,
    String fr,
    String it,
    String es,
    String original,
    bool isSystem,
    Database? db,
  ) async {
    await _dbTranslations.insertTranslation(
      uuid,
      name,
      isUi,
      en,
      de,
      fr,
      it,
      es,
      original,
      isSystem,
      db,
    );
  }

  Future<void> initializeSystemData(Database db) async {
    try {
      // UI translations (ui = 1)
      await insertTranslation(
        '7f62cbee-c5f7-4a13-9e4e-0d0f10b4e539',
        'trn_titleHome',
        true,
        'My Storage Locations',
        'Meine Lagerorte',
        'Mes lieux de stockage',
        'I miei luoghi di conservazione',
        'Mis lugares de almacenamiento',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '1c8c2d49-c58e-4b75-85ef-07eab12c3dc8',
        'trn_welcomeTxt',
        true,
        'Choose one of our suggestions or create a new storage location.',
        'Wähle einen unserer Vorschläge oder erstelle einen neuen Lagerort.',
        'Choisissez l’une de nos suggestions ou créez un nouveau lieu de stockage.',
        'Scegli uno dei nostri suggerimenti o crea un nuovo luogo di conservazione.',
        'Elige una de nuestras sugerencias o crea un nuevo lugar de almacenamiento.',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'bcdf6f20-c29e-4ef9-954f-7ecf987ac2a9',
        'trn_addSupliesListBtn',
        true,
        'Add Storage Location',
        'Lagerort hinzufügen',
        'Ajouter un lieu de stockage',
        'Aggiungi un luogo di conservazione',
        'Agregar un lugar de almacenamiento',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '22a9c945-8d51-4a50-95a8-98c7a3a2f1e4',
        'trn_navHome',
        true,
        'Home',
        'Startseite',
        'Accueil',
        'Home',
        'Inicio',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e9f5b7a1-6cf8-47f4-9b55-8fbdc52ed8b7',
        'trn_navProfile',
        true,
        'Profile',
        'Profil',
        'Profil',
        'Profilo',
        'Perfil',
        'de',
        true,
        db,
      );

      // Date picker dialog translations
      await insertTranslation(
        '4a9b2c8d-1e5f-4a7b-9c3d-6f8e2a4b7c9d',
        'trn_captureExpirationDate',
        true,
        'Capture Expiration Date',
        'Ablaufdatum erfassen',
        'Capturer la date d\'expiration',
        'Cattura data di scadenza',
        'Capturar fecha de vencimiento',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7b3c9e1f-4d8a-4e2b-8f5c-1a9d3e6f8b2c',
        'trn_verifyExpirationDate',
        true,
        'Verify Expiration Date',
        'Ablaufdatum überprüfen',
        'Vérifier la date d\'expiration',
        'Verifica data di scadenza',
        'Verificar fecha de vencimiento',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '2e8f4a9b-3c7d-4f1e-9a6b-5d8c2e7f4a9b',
        'trn_enterExpirationDate',
        true,
        'Enter Expiration Date',
        'Ablaufdatum eingeben',
        'Entrer la date d\'expiration',
        'Inserisci data di scadenza',
        'Ingresar fecha de vencimiento',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '9c5e1a7f-6b4d-4a8e-7f3c-2b9e5a8f1c7d',
        'trn_detected',
        true,
        'Detected',
        'Erkannt',
        'Détecté',
        'Rilevato',
        'Detectado',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '6f2a8c4e-9b7d-4e3f-8c1a-4f7e2a8c6f9b',
        'trn_pleaseVerifyAdjustDate',
        true,
        'Please verify or adjust the date:',
        'Bitte Datum prüfen oder anpassen:',
        'Veuillez vérifier ou ajuster la date:',
        'Verificare o regolare la data:',
        'Verifique o ajuste la fecha:',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '8e4b6f2a-7c9d-4a5e-8f2b-6a4e8f2b7c9d',
        'trn_confirm',
        true,
        'Confirm',
        'Bestätigen',
        'Confirmer',
        'Conferma',
        'Confirmar',
        'de',
        true,
        db,
      );

      // Camera / permission / error strings for MHD scan flow
      await insertTranslation(
        '399444c4-1391-45eb-8045-c707751d251b',
        'trn_initializingCamera',
        true,
        'Initializing camera...',
        'Kamera wird initialisiert...',
        'Initialisation de la caméra...',
        'Inizializzazione fotocamera...',
        'Inicializando cámara...',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7886b6f7-b74a-49f7-bcb2-922275b27ecf',
        'trn_errorPrefix',
        true,
        'Error',
        'Fehler',
        'Erreur',
        'Errore',
        'Error',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '010f7a4d-e02a-40fc-870f-e359b807cc38',
        'trn_cameraPermissionPermanentlyDenied',
        true,
        'Camera permission is permanently denied. Please enable it in settings.',
        'Kameraberechtigung ist dauerhaft verweigert. Bitte in den Einstellungen aktivieren.',
        'L\'autorisation de la caméra est définitivement refusée. Veuillez l\'activer dans les réglages.',
        'L\'autorizzazione della fotocamera è stata negata definitivamente. Abilitala nelle impostazioni.',
        'El permiso de la cámara está denegado permanentemente. Actívalo en los ajustes.',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '0d19aea4-9a68-412b-b727-00f081377d8d',
        'trn_cameraPermissionDenied',
        true,
        'Camera permission denied',
        'Kameraberechtigung verweigert',
        'Autorisation de la caméra refusée',
        'Autorizzazione della fotocamera negata',
        'Permiso de la cámara denegado',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '558848fa-2b2e-4b38-804b-2e5cec0f6522',
        'trn_errorCheckingCameraPermission',
        true,
        'Error checking camera permission',
        'Fehler beim Prüfen der Kameraberechtigung',
        'Erreur lors de la vérification de l\'autorisation de la caméra',
        'Errore durante la verifica dell\'autorizzazione della fotocamera',
        'Error al comprobar el permiso de la cámara',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '43ccff09-ed2b-42d0-85e0-d5a5601f6e82',
        'trn_errorInitializingCamera',
        true,
        'Error initializing camera',
        'Fehler beim Initialisieren der Kamera',
        'Erreur lors de l\'initialisation de la caméra',
        'Errore durante l\'inizializzazione della fotocamera',
        'Error al inicializar la cámara',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '5f6adabe-c837-4dd3-96e2-a565aeefca7d',
        'trn_cameraNotReady',
        true,
        'Camera is not ready. Please wait...',
        'Kamera ist noch nicht bereit. Bitte warten...',
        'La caméra n\'est pas prête. Veuillez patienter...',
        'La fotocamera non è pronta. Attendere...',
        'La cámara no está lista. Por favor espera...',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'fc11a4b5-6383-4311-8ed3-dea7f5fc850f',
        'trn_failedToCaptureImage',
        true,
        'Failed to capture image',
        'Bild konnte nicht aufgenommen werden',
        'Échec de la capture de l\'image',
        'Impossibile acquisire l\'immagine',
        'No se pudo capturar la imagen',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '1a4ba0cb-2500-41ea-bc16-4ec2d7fafade',
        'trn_errorCapturingImage',
        true,
        'Error capturing image',
        'Fehler beim Aufnehmen des Bildes',
        'Erreur lors de la capture de l\'image',
        'Errore durante l\'acquisizione dell\'immagine',
        'Error al capturar la imagen',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '5a2d8f4b-9e7c-4b3f-8d1a-4b5a2d8f4b9e',
        'trn_placeExpirationDateHere',
        true,
        'Place expiration date here',
        'Ablaufdatum hier platzieren',
        'Placer la date d\'expiration ici',
        'Posiziona la data di scadenza qui',
        'Colocar fecha de vencimiento aquí',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7c4f9a2e-8b5d-4f6a-9c3e-2f7c4f9a2e8b',
        'trn_expirationDateSaved',
        true,
        'Expiration date saved',
        'Ablaufdatum gespeichert',
        'Date d\'expiration sauvegardée',
        'Data di scadenza salvata',
        'Fecha de vencimiento guardada',
        'de',
        true,
        db,
      );

      // Notification translations (title and body with placeholders)
      await insertTranslation(
        'e1f4a6b7-c8d9-4e0f-a1b2-c3d4e5f6a7b8',
        'trn_notificationTitle',
        true,
        'Expiration reminder',
        'MHD-Erinnerung',
        'Rappel de péremption',
        'Promemoria scadenza',
        'Recordatorio de caducidad',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a2b3c4d5-e6f7-4809-b0a1-c2d3e4f5a6b7',
        'trn_notificationBody',
        true,
        "'{item}' expires soon (on {date})",
        "'{item}' läuft bald ab (am {date})",
        "'{item}' va bientôt expirer (le {date})",
        "'{item}' scade presto (il {date})",
        "'{item}' caduca pronto (el {date})",
        'de',
        true,
        db,
      );

      // Non-UI translations (ui = 0)
      await insertTranslation(
        '3a8f1ed7-4fa6-4c8a-bd2c-01a81b8533fa',
        'trn_deepFreezerLocCatName',
        false,
        'Deep Freezer',
        'Tiefkühltruhe',
        'Réfrigérateur',
        'Congelatore',
        'Congelador',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f73b0e1b-47af-414a-85cd-2b9903eddfd0',
        'trn_deepFreezerLocCatDesc',
        false,
        'Deep Freezer',
        'Tiefkühltruhe',
        'Réfrigérateur',
        'Congelatore',
        'Congelador',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '9d7c9ef8-1a14-4a97-92ce-24590f1f61a4',
        'trn_pantryLocCatName',
        false,
        'Pantry',
        'Vorratsschrank',
        'Garde-manger',
        'Dispensa',
        'Despensa',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '85d2a3fb-90be-4f2c-b8b0-2d4a6849d48a',
        'trn_pantryLocCatDesc',
        false,
        'Pantry',
        'Vorratsschrank',
        'Garde-manger',
        'Dispensa',
        'Despensa',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a7f5c9da-4c1a-4c37-b870-2c5aabf3de82',
        'trn_fridgeLocCatName',
        false,
        'Fridge',
        'Kühlschrank',
        'Réfrigérateur',
        'Frigorifero',
        'Refrigerador',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '704c3269-f6c9-4208-947d-8f8b353daf8c',
        'trn_fridgeLocCatDesc',
        false,
        'Fridge',
        'Kühlschrank',
        'Réfrigérateur',
        'Frigorifero',
        'Refrigerador',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e0b7d47f-6391-4e56-8f3b-4d7b85f1a2b3',
        'trn_milliliterUnit',
        false,
        'Milliliter',
        'Milliliter',
        'Millilitre',
        'Millilitro',
        'Mililitro',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '8c7e01b2-ef70-411b-9400-ea71d79e6003',
        'trn_kilogramUnit',
        false,
        'Kilogram',
        'Kilogramm',
        'Kilogrammes',
        'Chilogrammi',
        'Kilogramos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '3fe67aba-7dd9-42fc-99aa-9bbbb588adda',
        'trn_portionUnit',
        false,
        'Portion',
        'Portion',
        'Portion',
        'Portion',
        'Portion',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '71dc1dc4-1550-4ef5-8271-a30284db6a7d',
        'trn_literUnit',
        false,
        'Liter',
        'Liter',
        'Litres',
        'Litri',
        'Litros',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'c7e8f9a1-2b3c-4d5e-8f7a-6b9c1d2e3f40',
        'trn_breadItemCat',
        false,
        'Bread & Baked Goods',
        'Brot & Backwaren',
        'Pain et produits de boulangerie',
        'Pane e prodotti da forno',
        'Pan y productos de panadería',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b8c9d0e1-3f2b-4a1e-9c7d-5f6b2a3d8e91',
        'trn_milkItemCat',
        false,
        'Dairy Products & Eggs',
        'Milchprodukte & Eier',
        'Produits laitiers & œufs',
        'Prodotti lattiero-caseari & uova',
        'Productos lácteos y huevos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd1e2f3a4-5b6c-4d8e-9f10-1a2b3c4d5e6f',
        'trn_veggieItemCat',
        false,
        'Vegetables & Fruits',
        'Gemüse & Früchte',
        'Légumes & Fruits',
        'Verdure & Frutta',
        'Verduras & Frutas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e2f3a4b5-6c7d-4e9f-10a1-2b3c4d5e6f70',
        'trn_meatItemCat',
        false,
        'Meat & Fish',
        'Fleisch & Fisch',
        'Viande & Poisson',
        'Carne & Pesce',
        'Carne & Pescado',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f3a4b5c6-7d8e-4f10-1a2b-3c4d5e6f7081',
        'trn_drinksItemCat',
        false,
        'Drinks & Juices',
        'Getränke & Säfte',
        'Boissons & Jus',
        'Bevande & Succhi',
        'Bebidas & Zumos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a4b5c6d7-8e9f-411a-2b3c-4d5e6f708192',
        'trn_snacksItemCat',
        false,
        'Snacks & Sweets',
        'Snacks & Süßigkeiten',
        'Snacks & Friandises',
        'Snack & Dolci',
        'Aperitivos & Dulces',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b5c6d7e8-9f10-412b-3c4d-5e6f708192a3',
        'trn_spicesItemCat',
        false,
        'Spices',
        'Gewürze',
        'Épices',
        'Spezie',
        'Especias',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'c6d7e8f9-10a1-4b3c-4d5e-6f708192a3b4',
        'trn_cleaningItemCat',
        false,
        'Cleaning',
        'Reinigungsmittel',
        'Nettoyage',
        'Pulizia',
        'Limpieza',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd7e8f910-a1b2-4c3d-e5f6-7890abcde123',
        'trn_petsItemCat',
        false,
        'Pets',
        'Haustiere',
        'Animaux de compagnie',
        'Animali domestici',
        'Mascotas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e8f910a1-b2c3-4d5e-f678-90abcdef1234',
        'trn_nonfoodItemCat',
        false,
        'Household Items & Non-Food',
        'Haushaltsartikel & Non-Food',
        'Articles ménagers & Non-alimentaire',
        'Articoli per la casa & Non alimentari',
        'Artículos para el hogar & No alimentarios',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f910a1b2-c3d4-4e5f-7890-abcdef123456',
        'trn_coffeeItemCat',
        false,
        'Coffee & Tea',
        'Kaffee & Tee',
        'Café & Thé',
        'Caffè & Tè',
        'Café & Té',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '0910a1b2-c3d4-4f5e-7890-abcdef654321',
        'trn_seasonigItemCat',
        false,
        'Seasoning Sauces',
        'Würzsoßen',
        'Sauces assaisonnées',
        'Salse condimento',
        'Salsas condimentadas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '1a2b3c4d-5e6f-4121-92a3-b4c5d6e7f809',
        'trn_medicineItemCat',
        false,
        'Medicine',
        'Medizin',
        'Médicaments',
        'Medicina',
        'Medicina',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '2b3c4d5e-6f70-4232-a3b4-c5d6e7f80910',
        'trn_babyItemCat',
        false,
        'Baby',
        'Baby',
        'Bébé',
        'Bebè',
        'Bebé',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '3c4d5e6f-7081-4343-b4c5-d6e7f8091011',
        'trn_cannedItemCat',
        false,
        'Canned Food & Preserves',
        'Konserven & Eingemachtes',
        'Conserves & Confitures',
        'Cibi in scatola & conserve',
        'Alimentos enlatados & Conservas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '4d5e6f70-8192-4454-c5d6-e7f809101112',
        'trn_preparedItemCat',
        false,
        'Prepared Meals',
        'Fertiggerichte',
        'Repas préparés',
        'Piatti pronti',
        'Comidas preparadas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '5e6f7081-92a3-4565-d6e7-f80910111213',
        'trn_stapleItemCat',
        false,
        'Staple Food',
        'Grundnahrungsmittel',
        'Aliments de base',
        'Alimenti di base',
        'Alimentos básicos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '6f708192-a3b4-4676-e7f8-091011121314',
        'trn_specialItemCat',
        false,
        'Special Food',
        'Spezialprodukte',
        'Produits spéciaux',
        'Prodotti speciali',
        'Productos especiales',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '708192a3-b4c5-4787-f809-101112131415',
        'trn_bakeItemCat',
        false,
        'Baking Ingredients',
        'Backzutaten',
        'Ingrédients de pâtisserie',
        'Ingredienti per la panificazione',
        'Ingredientes para hornear',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '8192a3b4-c5d6-4898-f809-111213141516',
        'trn_compartmentLoc',
        false,
        'Compartment',
        'Fach',
        'Compartiment',
        'Scomparto',
        'Compartimento',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '92a3b4c5-d6e7-49a9-1011-121314151617',
        'trn_basketLoc',
        false,
        'Basket',
        'Korb',
        'Panier',
        'Cesto',
        'Cesta',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a3b4c5d6-e7f8-4aba-1112-131415161718',
        'trn_drawerLoc',
        false,
        'Drawer',
        'Schublade',
        'Tiroir',
        'Cassetto',
        'Cajón',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b4c5d6e7-f809-4bcb-1213-141516171819',
        'trn_tinUnit',
        false,
        'Tin',
        'Dose',
        'Boîte',
        'Lattina',
        'Lata',
        'de',
        true,
        db,
      );

      // Plural forms for units
      await insertTranslation(
        '0a3c6b2e-9b4f-4e7a-9d21-12f3a4c5b6d7',
        'trn_pieceUnit_plural',
        false,
        'Pieces',
        'Stück',
        'Pièces',
        'Pezzi',
        'Piezas',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '1b4d7c3f-ac50-4f8b-9e32-23f4b5c6d7e8',
        'trn_milliliterUnit_plural',
        false,
        'Milliliters',
        'Milliliter',
        'Millilitres',
        'Millilitri',
        'Mililitros',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '2c5e8d40-bd61-509c-af43-34f5c6d7e8f9',
        'trn_milligrammUnit_plural',
        false,
        'Milligrams',
        'Milligramm',
        'Milligrammes',
        'Milligrammi',
        'Miligramos',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '3d6f9e51-ce72-51ad-b054-45f6d7e8f9a0',
        'trn_gramUnit_plural',
        false,
        'Grams',
        'Gramm',
        'Grammes',
        'Grammi',
        'Gramos',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '4e701f62-df83-52be-c165-56f7e8f9a0b1',
        'trn_kilogramUnit_plural',
        false,
        'Kilograms',
        'Kilogramm',
        'Kilogrammes',
        'Chilogrammi',
        'Kilogramos',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '5f812073-e094-53cf-d276-67f8f9a0b1c2',
        'trn_literUnit_plural',
        false,
        'Liters',
        'Liter',
        'Litres',
        'Litri',
        'Litros',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '60923184-f1a5-54d0-e387-78f9a0b1c2d3',
        'trn_packageUnit_plural',
        false,
        'Packages',
        'Packungen',
        'Paquets',
        'Pacchetti',
        'Paquetes',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '71a34295-02b6-55e1-f498-89a0b1c2d3e4',
        'trn_bottleUnit_plural',
        false,
        'Bottles',
        'Flaschen',
        'Bouteilles',
        'Bottiglie',
        'Botellas',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '82b453a6-13c7-56f2-0519-9ab1c2d3e4f5',
        'trn_boxUnit_plural',
        false,
        'Boxes',
        'Schachteln',
        'Boîtes',
        'Scatole',
        'Cajas',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '93c564b7-24d8-5703-162a-abc2d3e4f506',
        'trn_tinUnit_plural',
        false,
        'Tins',
        'Dosen',
        'Boîtes',
        'Lattine',
        'Latas',
        'de',
        true,
        db,
      );
      await insertTranslation(
        'a4d675c8-35e9-5814-273b-bcd3e4f50617',
        'trn_jarUnit_plural',
        false,
        'Jars',
        'Gläser',
        'Bocaux',
        'Barattoli',
        'Tarros',
        'de',
        true,
        db,
      );
      await insertTranslation(
        'b5e786d9-46fa-5925-384c-cde4f5061728',
        'trn_bagUnit_plural',
        false,
        'Bags',
        'Beutel',
        'Sacs',
        'Sacchetti',
        'Bolsas',
        'de',
        true,
        db,
      );
      await insertTranslation(
        'c6f897ea-570b-5a36-495d-def506172839',
        'trn_portionUnit_plural',
        false,
        'Portions',
        'Portionen',
        'Portions',
        'Porzioni',
        'Porciones',
        'de',
        true,
        db,
      );
      await insertTranslation(
        'd709a8fb-681c-5b47-5a6e-ef061728394a',
        'trn_tubeUnit_plural',
        false,
        'Tubes',
        'Tuben',
        'Tubes',
        'Tubi',
        'Tubos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'c5d6e7f8-0910-4cdc-1314-151617181920',
        'trn_topLocAttr',
        false,
        'Top',
        'Oben',
        'Haut',
        'Sopra',
        'Arriba',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd6e7f809-1011-4ded-1415-161718192021',
        'trn_bottomLocAttr',
        false,
        'Bottom',
        'Unten',
        'Bas',
        'Sotto',
        'Abajo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e7f80910-1112-4efe-1516-171819202122',
        'trn_rightLocAttr',
        false,
        'Right',
        'Rechts',
        'Droite',
        'Destra',
        'Derecha',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f8091011-1213-4fff-1617-181920212223',
        'trn_leftLocAttr',
        false,
        'Left',
        'Links',
        'Gauche',
        'Sinistra',
        'Izquierda',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '09101112-1314-5001-1718-192021222324',
        'trn_backLocAttr',
        false,
        'Back',
        'Hinten',
        'Arrière',
        'Indietro',
        'Atrás',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '10111213-1415-5112-1617-202122232425',
        'trn_middleLocAttr',
        false,
        'Middle',
        'Mitte',
        'Milieu',
        'Medio',
        'Medio',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '11121314-1516-5223-1718-212223242526',
        'trn_frontLocAttr',
        false,
        'Front',
        'Vorne',
        'Avant',
        'Davanti',
        'Frente',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd4c6a2d0-2a6e-4c2e-8d7b-6d3a9c8f1e2f',
        'trn_newSuppliesListTxt',
        true,
        'New Storage Location',
        'Neuer Lagerort',
        'Nouveau lieu de stockage',
        'Nuovo luogo di conservazione',
        'Nuevo lugar de almacenamiento',
        'de',
        true,
        db,
      );

      // Toast/Message translations
      await insertTranslation(
        '3f8b1f21-6f8e-4f0e-a6a2-7b9c1d2e3f4a',
        'trn_itemDeleted',
        true,
        'Item deleted',
        'Artikel gelöscht',
        'Article supprimé',
        'Articolo eliminato',
        'Artículo eliminado',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '4b2c3d4e-5f60-4718-9a0b-1c2d3e4f5a6b',
        'trn_listCreated',
        true,
        'Location created',
        'Ort erstellt',
        'Lieu créé',
        'Luogo creato',
        'Lugar creado',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '5c3d4e5f-6071-4829-ab1c-2d3e4f5a6b7c',
        'trn_listDeleted',
        true,
        'Location deleted',
        'Ort gelöscht',
        'Lieu supprimé',
        'Luogo eliminato',
        'Lugar eliminado',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '6d4e5f60-7182-493a-bc2d-3e4f5a6b7c8d',
        'trn_listUpdated',
        true,
        'Location updated',
        'Ort aktualisiert',
        'Lieu mis à jour',
        'Luogo aggiornato',
        'Lugar actualizado',
        'de',
        true,
        db,
      );

      // Relative notification texts
      await insertTranslation(
        '9a7b6c5d-4e3f-2a1b-0c9d-8e7f6a5b4c3d',
        'trn_notificationInDays',
        true,
        "'{item}' expires in {days} days",
        "'{item}' läuft in {days} Tagen ab",
        "'{item}' expire dans {days} jours",
        "'{item}' scade tra {days} giorni",
        "'{item}' vence en {days} días",
        'de',
        true,
        db,
      );
      await insertTranslation(
        '8b6c5d4e-3f2a-1b0c-9d8e-7f6a5b4c3d2e',
        'trn_notificationToday',
        true,
        "'{item}' expires today",
        "'{item}' läuft heute ab",
        "'{item}' expire aujourd'hui",
        "'{item}' scade oggi",
        "'{item}' vence hoy",
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e5f7b3c1-3b7f-4d1a-9c8e-7e4a1d9f2a3b',
        'trn_cameraBtn',
        true,
        'Camera',
        'Kamera',
        'Caméra',
        'Fotocamera',
        'Cámara',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f6a8c4d2-4c8f-5e2b-0d9f-8f5b2e0a3c4d',
        'trn_galleryBtn',
        true,
        'Gallery',
        'Galerie',
        'Galerie',
        'Galleria',
        'Galería',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a7b9d5e3-5d9f-6f3c-1e0a-9f6c3d1b2e3f',
        'trn_saveBtn',
        true,
        'Save',
        'Speichern',
        'Enregistrer',
        'Salva',
        'Guardar',
        'de',
        true,
        db,
      );

      // Settings / Debug / Transfer (UI)
      await insertTranslation(
        '5cf4b354-a012-4050-bfb5-917fb497add5',
        'trn_settingsTitle',
        true,
        'Settings',
        'Einstellungen',
        'Paramètres',
        'Impostazioni',
        'Ajustes',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45d52ab6-721d-446c-9f2d-9e7d607c78fb',
        'trn_backBtn',
        true,
        'Back',
        'Zurück',
        'Retour',
        'Indietro',
        'Atrás',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f59fecd7-fd1b-448b-a3e7-14a78828b57d',
        'trn_okBtn',
        true,
        'OK',
        'OK',
        'OK',
        'OK',
        'OK',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f8ced279-c8b1-48c9-a170-be482fd7b130',
        'trn_debugDriveSync',
        true,
        'Debug (Drive Sync)',
        'Debug (Drive Sync)',
        'Debug (Drive Sync)',
        'Debug (Drive Sync)',
        'Debug (Drive Sync)',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b060c720-6925-4208-b196-c13e15832f72',
        'trn_syncNow',
        true,
        'Sync now',
        'Jetzt syncen',
        'Synchroniser maintenant',
        'Sincronizza ora',
        'Sincronizar ahora',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '6cdbcc0a-503b-4c51-84f3-75449c8e04c7',
        'trn_driveShowFiles',
        true,
        'Show Drive files',
        'Drive-Dateien anzeigen',
        'Afficher les fichiers Drive',
        'Mostra file Drive',
        'Mostrar archivos de Drive',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '1cc11d6c-ede0-4107-8673-0de83ec53e93',
        'trn_driveAppDataFolderTitle',
        true,
        'Drive appDataFolder',
        'Drive appDataFolder',
        'Drive appDataFolder',
        'Drive appDataFolder',
        'Drive appDataFolder',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '68531188-53e9-4ce2-9792-42c1907a3e8a',
        'trn_driveFilesNotAvailable',
        true,
        'Drive files: not available (only works on Android + signed in)',
        'Drive-Dateien: nicht verfügbar (nur Android + Anmeldung)',
        'Fichiers Drive : non disponible (Android + connecté)',
        'File Drive: non disponibile (Android + accesso)',
        'Archivos de Drive: no disponible (Android + sesión iniciada)',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'ede435db-e7ce-48bf-b331-5794ccda8eb5',
        'trn_driveFilesEmpty',
        true,
        'Drive files: (empty)',
        'Drive-Dateien: (leer)',
        'Fichiers Drive : (vide)',
        'File Drive: (vuoto)',
        'Archivos de Drive: (vacío)',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'c98bb27f-a0b2-4132-a8bf-89d8e94e234a',
        'trn_syncCompleted',
        true,
        'Sync completed',
        'Sync abgeschlossen',
        'Synchronisation terminée',
        'Sync completata',
        'Sincronización completada',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '1b50ea0c-0c81-426e-83da-c1c23bf8899e',
        'trn_syncFailed',
        true,
        'Sync failed',
        'Sync fehlgeschlagen',
        'Synchronisation échouée',
        'Sync non riuscita',
        'Sincronización fallida',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '1cda47ed-41cf-4d3d-9241-59ef702bd3b8',
        'trn_failedGenerateQrCode',
        true,
        'Failed to generate QR code',
        'QR-Code konnte nicht erzeugt werden',
        'Impossible de générer le code QR',
        'Impossibile generare il QR code',
        'No se pudo generar el código QR',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'bcffef81-5b5d-4d57-b3a7-ed9c9e827bdd',
        'trn_transferCompleted',
        true,
        'Transfer completed',
        'Transfer abgeschlossen',
        'Transfert terminé',
        'Trasferimento completato',
        'Transferencia completada',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '8eee2fae-f453-4ad0-ad0b-871863d4668b',
        'trn_transferFailed',
        true,
        'Transfer failed',
        'Transfer fehlgeschlagen',
        'Transfert échoué',
        'Trasferimento non riuscito',
        'Transferencia fallida',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12157bd6-4c48-4591-8845-82d6f560da43',
        'trn_deviceAndroid',
        true,
        'Android',
        'Android',
        'Android',
        'Android',
        'Android',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'c51be16e-9e79-4d97-921a-b0315282031a',
        'trn_deviceIphone',
        true,
        'iPhone',
        'iPhone',
        'iPhone',
        'iPhone',
        'iPhone',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '3806acc3-cd19-44eb-a9fe-447da3c7da19',
        'trn_driveDebugStatusInit',
        true,
        'Drive Debug (status/init)',
        'Drive Debug (Status/Init)',
        'Drive Debug (statut/init)',
        'Drive Debug (stato/init)',
        'Drive Debug (estado/init)',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'c1f0a3b5-6d7e-4a2b-9c81-5a6b7c8d9e0f',
        'trn_createBtn',
        true,
        'Create',
        'Anlegen',
        'Créer',
        'Crea',
        'Crear',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b8c0e6f4-6e0a-4c4d-2f1b-0e7d4e2c3f5a',
        'trn_newSuppliesListLabel',
        true,
        'Location Name',
        'Name des Ortes',
        'Nom du lieu',
        'Nome del luogo',
        'Nombre del lugar',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd8f2e6a9-7c4b-4e1a-9d3b-5b6c7d8e9f10',
        'trn_addItemBtn',
        true,
        'Add Supplies Item',
        'Vorratsartikel hinzufügen',
        'Ajouter un article de fournitures',
        'Aggiungi articolo di forniture',
        'Agregar artículo de suministros',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f0a1b2c3-d4e5-4f67-890a-b1c2d3e4f5a6',
        'trn_itemScreenEmptyTxt',
        true,
        "You don't have any supplies items in this storage location yet. \nAdd the first item.",
        'Du hast noch keine Vorratsartikel in diesem Lagerort. \nFüge den ersten Artikel hinzu.',
        "Vous n'avez encore aucun article de fournitures dans ce lieu de stockage. \nAjoutez le premier article.",
        "Non hai ancora articoli di forniture in questo luogo di conservazione. \nAggiungi il primo articolo.",
        "Aún no tienes artículos de suministros en este lugar de almacenamiento. \nAgrega el primer artículo.",
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a1b2c3d4-e5f6-4789-0abc-d1e2f3a4b5c6',
        'trn_itemScreenTxt',
        true,
        "Items in this storage location:",
        'Artikel in diesem Lagerort:',
        "Articles dans ce lieu de stockage:",
        "Articoli in questo luogo di conservazione:",
        "Artículos en este lugar de almacenamiento:",
        'de',
        true,
        db,
      );

      await insertTranslation(
        '4c552d74-2c1f-4b77-a54e-d4b48c914cd1',
        'trn_newItemTxt',
        true,
        "What do you want to enter?",
        'Was möchtest Du eintragen?',
        "Qu'est-ce que tu veux entrer?",
        "Cosa vuoi inserire?",
        "¿Qué quieres ingresar?",
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e962f38b-7aff-4d02-aed3-4bdc5cfc9e22',
        'trn_newItemLabel',
        true,
        "New Item",
        'Neuer Artikel',
        'Nouvel article',
        'Nuovo articolo',
        'Nuevo artículo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f1a2b3c4-d5e6-4f67-890a-b1c2d3e4f5a6',
        'trn_pieceUnit',
        false,
        'Piece',
        'Stück',
        'Pièce',
        'Pezzo',
        'Pieza',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a1b2c3d4-e5f6-4a7b-8c9d-a1b2c3d4e5f6',
        'trn_packageUnit',
        false,
        'Package',
        'Packung',
        'Paquet',
        'Pacchetto',
        'Paquete',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7a3de9c2-6b18-4e67-9f02-0e1d2c3b4a5f',
        'trn_expiredItemConfirm',
        true,
        'This item is expired. Do you want to add it anyway?',
        'Dieser Artikel ist abgelaufen. Möchtest Du ihn trotzdem hinzufügen?',
        "Cet article est périmé. Voulez-vous l'ajouter quand même ?",
        'Questo articolo è scaduto. Vuoi aggiungerlo comunque?',
        'Este artículo está caducado. ¿Deseas añadirlo igualmente?',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-90ab-4cde-8f01-234567890abc',
        'trn_sugarItem',
        false,
        'Sugar',
        'Zucker',
        'Sucre',
        'Zucchero',
        'Azúcar',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-0abc-4def-8f12-34567890abcd',
        'trn_flourItem',
        false,
        'Flour',
        'Mehl',
        'Farine',
        'Farina',
        'Harina',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-1bcd-4ef0-8f23-4567890abcde',
        'trn_saltItem',
        false,
        'Salt',
        'Salz',
        'Sel',
        'Sale',
        'Sal',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-2cde-4f01-8f34-567890abcdef',
        'trn_riceItem',
        false,
        'Rice',
        'Reis',
        'Riz',
        'Riso',
        'Arroz',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-3def-4f12-8f45-67890abcdef0',
        'trn_noodleItem',
        false,
        'Noodles',
        'Nudeln',
        'Nouilles',
        'Tagliatelle',
        'Fideos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-4ef0-4f23-8f56-7890abcdef12',
        'trn_potatoeItem',
        false,
        'Potatoes',
        'Kartoffeln',
        'Pommes de terre',
        'Patate',
        'Patatas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-5f01-4f34-8f67-890abcdef123',
        'trn_cerealsItem',
        false,
        'Cereals',
        'Cerealien',
        'Céréales',
        'Cereali',
        'Cereales',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-6f12-4f45-8f78-901bcdef2345',
        'trn_waterItem',
        false,
        'Water',
        'Wasser',
        'Eau',
        'Acqua',
        'Agua',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-7f23-4f56-8f89-012cdef34567',
        'trn_juiceItem',
        false,
        'Juice',
        'Saft',
        'Jus',
        'Succo',
        'Jugo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '01234567-8f34-4f67-8f90-123def456789',
        'trn_softdrinkItem',
        false,
        'Softdrinks',
        'Softdrinks',
        'Boissons gazeuses',
        'Bibite',
        'Refrescos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-9f45-4f78-8fa1-234ef56789ab',
        'trn_alcoholItem',
        false,
        'Alcohol',
        'Alkohol',
        'Alcool',
        'Alcol',
        'Alcohol',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-af56-4f89-8fb2-345ef6789abc',
        'trn_coffeeItem',
        false,
        'Coffee',
        'Kaffee',
        'Café',
        'Caffè',
        'Café',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-bf67-4f90-8fc3-456ef789abcd',
        'trn_teaItem',
        false,
        'Tea',
        'Tee',
        'Thé',
        'Tè',
        'Té',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-cf78-4fa1-8fd4-567ef89abcde',
        'trn_saladItem',
        false,
        'Salad',
        'Salat',
        'Salade',
        'Insalata',
        'Ensalada',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-df89-4fb2-8fe5-678f89abcde0',
        'trn_cucumberItem',
        false,
        'Cucumbers',
        'Gurken',
        'Concombres',
        'Cetrioli',
        'Pepinos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-ef90-4fc3-8ff6-789f90abcde1',
        'trn_tomatoItem',
        false,
        'Tomatoes',
        'Tomaten',
        'Tomates',
        'Pomodori',
        'Tomates',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-f0a1-4fd4-8f07-89af01abcde2',
        'trn_paprikaItem',
        false,
        'Paprikas',
        'Paprikas',
        'Paprikas',
        'Paprikas',
        'Paprikas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-01b2-4fe5-8f18-9abf12abcde3',
        'trn_appleItem',
        false,
        'Apples',
        'Äpfel',
        'Pommes',
        'Mele',
        'Manzanas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-12c3-4ff6-8f29-0bcf23abcde4',
        'trn_orangeItem',
        false,
        'Oranges',
        'Orangen',
        'Oranges',
        'Arancie',
        'Naranjas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '5e139064-59c7-4edb-a101-c4a3791cd044',
        'trn_cherryItem',
        false,
        'Cherries',
        'Kirschen',
        'Cerises',
        'Ciliegie',
        'Ciruelas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-34e5-5018-8f4b-2def45abcde6',
        'trn_peachItem',
        false,
        'Peaches',
        'Pfirsiche',
        'Pêches',
        'Pescas',
        'Melocotones',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-45f6-5029-8f5c-3ef056abcde7',
        'trn_blueberryItem',
        false,
        'Blueberries',
        'Heidelbeeren',
        'Myrtille',
        'Mirtilles',
        'Arándanes',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-56a7-503a-8f6d-4f1072abcde8',
        'trn_strawberryItem',
        false,
        'Strawberries',
        'Erdbeeren',
        'Fraises',
        'Fragole',
        'Fresas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-67b8-504b-8f7e-5f2183abcde9',
        'trn_lemonItem',
        false,
        'Lemons',
        'Zitronen',
        'Citrons',
        'Limoni',
        'Limones',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-78c9-505c-8f8f-6f3284abcdea',
        'trn_peasItem',
        false,
        'Peas',
        'Erbsen',
        'Pois',
        'Piselli',
        'Frijoles',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-89da-506d-8f90-7f4385abcdeb',
        'trn_carrotItem',
        false,
        'Carrots',
        'Karotten',
        'Carottes',
        'Carote',
        'Zanahorias',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-9aeb-507e-8fa1-8f5486abcdec',
        'trn_milkItem',
        false,
        'Milk',
        'Milch',
        'Lait',
        'Latte',
        'Leche',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-abcd-508f-8fb2-9f6587abcdef',
        'trn_yoghurtItem',
        false,
        'Yoghurt',
        'Joghurt',
        'Yaourt',
        'Yogurt',
        'Yogur',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-bcde-5090-8fc3-0f7688abcdef',
        'trn_cheeseItem',
        false,
        'Cheese',
        'Käse',
        'Fromage',
        'Formaggio',
        'Queso',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '01234567-cdef-50a1-8fd4-1f8799abcdef',
        'trn_butterItem',
        false,
        'Butter',
        'Butter',
        'Beurre',
        'Burro',
        'Mantequilla',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-def0-50b2-8fe5-2f98a0abcdef',
        'trn_eggsItem',
        false,
        'Eggs',
        'Eier',
        'Oeufs',
        'Uova',
        'Huevos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-ef01-50c3-8ff6-3f09b1abcdef',
        'trn_beefItem',
        false,
        'Beef',
        'Rindfleisch',
        'Boeuf',
        'Manzo',
        'Carne de res',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-f012-50d4-8f07-4f1ab2abcdef',
        'trn_porkItem',
        false,
        'Pork',
        'Schweinefleisch',
        'Porc',
        'Maiale',
        'Cerdo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-0012-50e5-8f18-5f2bc3abcdef',
        'trn_vealItem',
        false,
        'Veal',
        'Kalbfleisch',
        'Veau',
        'Vitello',
        'Ternera',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-1123-50f6-8f29-6f3cd4abcdef',
        'trn_chickenItem',
        false,
        'Chicken',
        'Hähnchenfleisch',
        'Poulet',
        'Pollo',
        'Pollo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-2234-5107-8f3a-7f4de5abcdef',
        'trn_fishItem',
        false,
        'Fish',
        'Fisch',
        'Poisson',
        'Pesce',
        'Pescado',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-3345-5118-8f4b-8f5ef6abcdef',
        'trn_meatItem',
        false,
        'Meat',
        'Fleisch',
        'Viande',
        'Carne',
        'Carne',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-4456-5129-8f5c-9f6ef7abcdef',
        'trn_salamiItem',
        false,
        'Salami',
        'Salami',
        'Salami',
        'Salame',
        'Salami',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-5567-5140-8f6d-af7ef8abcdef',
        'trn_sausagesItem',
        false,
        'Sausages',
        'Würstchen',
        'Saucisses',
        'Salsicce',
        'Salchichas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '01234567-6678-5151-8f7e-bf8ef9abcdef',
        'trn_breadItem',
        false,
        'Bread',
        'Brot',
        'Pain',
        'Pane',
        'Pan',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-7789-5162-8f8f-cf9f0aabcdef',
        'trn_toastItem',
        false,
        'Toast',
        'Toastbrot',
        'Toast',
        'Toast',
        'Toast',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-889a-5173-8f90-d0a1b2abcdef',
        'trn_breadrollItem',
        false,
        'Bread Rolls',
        'Brötchen',
        'Petits pains',
        'Panini',
        'Panecillos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-99ab-5184-8fa1-e1b2c3abcdef',
        'trn_cakeItem',
        false,
        'Cake',
        'Kuchen',
        'Gâteau',
        'Torta',
        'Pastel',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-aabb-5195-8fb2-f2c3d4abcdef',
        'trn_cookiesItem',
        false,
        'Cookies',
        'Kekse',
        'Cookies',
        'Biscotti',
        'Galletas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-bbcc-51a6-8fc3-03d4e5abcdef',
        'trn_chipsItem',
        false,
        'Potato Chips',
        'Chips',
        'Chips',
        'Patatine',
        'Papas fritas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-ccdd-51b7-8fd4-14e5f6abcdef',
        'trn_chocoItem',
        false,
        'Chocolate',
        'Schokolade',
        'Chocolat',
        'Cioccolato',
        'Chocolate',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-ddee-51c8-8fe5-25f6a7abcdef',
        'trn_gumItem',
        false,
        'Fruit Gum',
        'Fruchtgummi',
        'Chewing-gum',
        'Chewing-gum',
        'Chicle',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-eeff-51d9-8ff6-36f7b8abcdef',
        'trn_nutsItem',
        false,
        'Nuts',
        'Nüsse',
        'Noix',
        'Noci',
        'Nueces',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-ff00-51ea-8f07-47f8c9abcdef',
        'trn_pepperItem',
        false,
        'Pepper',
        'Pfeffer',
        'Poivre',
        'Pepe',
        'Pimienta',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '01234567-0011-51fb-8f18-58f9d0abcdef',
        'trn_curryItem',
        false,
        'Curry',
        'Curry',
        'Curry',
        'Curry',
        'Curry',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-1122-520c-8f29-69f0e1abcdef',
        'trn_spiceItem',
        false,
        'Spices',
        'Gewürze',
        'Épices',
        'Spezie',
        'Especias',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-2233-521d-8f3a-7af1f2abcdef',
        'trn_garlicItem',
        false,
        'Garlic',
        'Knoblauch',
        'Ail',
        'Aglio',
        'Ajo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-3344-522e-8f4b-8bf2f3abcdef',
        'trn_cleaningItem',
        false,
        'Cleaning Products',
        'Reinigungsmittel',
        'Produits de nettoyage',
        'Prodotti per la pulizia',
        'Productos de limpieza',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-4455-523f-8f5c-9cf3f4abcdef',
        'trn_soapItem',
        false,
        'Soap',
        'Seife',
        'Savon',
        'Sapone',
        'Jabón',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-5566-5250-8f6d-0df4f5abcdef',
        'trn_kitchenrollItem',
        false,
        'Kitchen Roll',
        'Küchenrolle',
        'Essuie-tout',
        'Rotolo di carta da cucina',
        'Papel de cocina',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-6677-5261-8f7e-1ef5f6abcdef',
        'trn_alufoilItem',
        false,
        'Aluminium Foil',
        'Alufolie',
        'Papier aluminium',
        'Carta stagnola',
        'Papel de aluminio',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-7788-5272-8f8f-2ff6f7abcdef',
        'trn_garbagebagItem',
        false,
        'Garbage Bags',
        'Müllbeutel',
        'Sacs poubelle',
        'Sacchi della spazzatura',
        'Bolsas de basura',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-8899-5283-8f90-30f7f8abcdef',
        'trn_petsItem',
        false,
        'Pets',
        'Haustiere',
        'Animaux de compagnie',
        'Animali domestici',
        'Mascotas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-99aa-5294-8fa1-41f8f9abcdef',
        'trn_wetdogfoodItem',
        false,
        'Wet Dog Food',
        'Nassfutter Hunde',
        'Nourriture humide pour chiens',
        'Cibo umido per cani',
        'Comida húmeda para perros',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '01234567-abbc-52a5-8fb2-52f0fababcdef',
        'trn_wetcatfoodItem',
        false,
        'Wet Cat Food',
        'Nassfutter Katzen',
        'Nourriture humide pour chats',
        'Cibo umido per gatti',
        'Comida húmeda para gatos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-abcd-52b6-8fc3-63f1fabbcdef',
        'trn_fishfoodItem',
        false,
        'Fish Food',
        'Fischfutter',
        'Nourriture pour poissons',
        'Cibo per pesci',
        'Comida para peces',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-bcde-52c7-8fd4-74f2facebcdef',
        'trn_drydogfoodItem',
        false,
        'Dry Dog Food',
        'Trockenfutter Hunde',
        'Nourriture sèche pour chiens',
        'Cibo secco per cani',
        'Comida seca para perros',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-cdef-52d8-8fe5-85f3fbacebcdef',
        'trn_drycatfoodItem',
        false,
        'Dry Cat Food',
        'Trockenfutter Katzen',
        'Nourriture sèche pour chats',
        'Cibo secco per gatti',
        'Comida seca para gatos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-def0-52e9-8ff6-96f4fcabecdef',
        'trn_ketchupItem',
        false,
        'Ketchup',
        'Ketchup',
        'Ketchup',
        'Ketchup',
        'Kétchup',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-ef01-52fa-8f07-a7f5fdbabecdef',
        'trn_garlicsauceItem',
        false,
        'Garlic Sauce',
        'Knoblauchsoße',
        "Sauce à l'ail",
        'Salsa all\'aglio',
        'Salsa de ajo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-ff02-530b-8f18-b8f6fedabecdef',
        'trn_mustardItem',
        false,
        'Mustard',
        'Senf',
        'Moutarde',
        'Senape',
        'Mostaza',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-0103-531c-8f29-c9f7fedabecdef',
        'trn_mayoItem',
        false,
        'Mayonnaise',
        'Mayonnaise',
        'Mayonnaise',
        'Maionese',
        'Mayonesa',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-1204-532d-8f3a-daf8fedabecdef',
        'trn_oilItem',
        false,
        'Oil',
        'Öl',
        'Huile',
        'Olio',
        'Aceite',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-2305-533e-8f4b-ebf9fedabecdef',
        'trn_vinegarItem',
        false,
        'Vinegar',
        'Essig',
        'Vinaigre',
        'Aceto',
        'Vinagre',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '01234567-3406-534f-8f5c-fb0afedabecdef',
        'trn_medicineItem',
        false,
        'Medicine',
        'Medizin',
        'Médicaments',
        'Medicina',
        'Medicina',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-4507-5360-8f6d-0c1bfedabecdef',
        'trn_babyItem',
        false,
        'Baby',
        'Baby',
        'Bébé',
        'Bambino',
        'Bebé',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-5608-5371-8f7e-1d2cfedabecdef',
        'trn_diaperItem',
        false,
        'Diaper',
        'Windeln',
        'Couches',
        'Pannolini',
        'Pañales',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-6709-5382-8f8f-2e3dfedabecdef',
        'trn_knitItem',
        false,
        'Porridge',
        'Brei',
        'Porridge',
        'Porridge',
        'Porridge',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-7810-5393-8f90-3feefedabecdef',
        'trn_marmeladeItem',
        false,
        'Marmalade',
        'Marmelade',
        'Marmelade',
        'Marmellata',
        'Mermelada',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-8911-53a4-8fa1-4f5ffedabecdef',
        'trn_stewItem',
        false,
        'Stew',
        'Eintopf',
        'Ragoût',
        'Stufato',
        'Guiso',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-9a12-53b5-8fb2-5f60fedabecdef',
        'trn_cornItem',
        false,
        'Corn',
        'Mais',
        'Maïs',
        'Mais',
        'Maíz',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-ab23-53c6-8fc3-6f71fedabecdef',
        'trn_beansItem',
        false,
        'Beans',
        'Bohnen',
        'Haricots',
        'Fagioli',
        'Frijoles',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-bc34-53d7-8fd4-7f82fedabecdef',
        'trn_soupItem',
        false,
        'Soup',
        'Suppe',
        'Soupe',
        'Zuppa',
        'Sopa',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '90123456-cd45-53e8-8fe5-8f93fedabecdef',
        'trn_prepItem',
        false,
        'Prepared Food',
        'Fertiggericht',
        'Plats préparés',
        'Cibo preparato',
        'Comida preparada',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '01234567-de56-53f9-8ff6-9fa4fedabecdef',
        'trn_specialfoodItem',
        false,
        'Special Food',
        'Spezialprodukte',
        'Aliments spéciaux',
        'Prodotti speciali',
        'Alimentos especiales',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-ef67-540a-9007-0fb5fedabecdef',
        'trn_bakingpowderItem',
        false,
        'Baking Powder',
        'Backpulver',
        'Levure chimique',
        'Lievito in polvere',
        'Polvo de hornear',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-f078-541b-9008-1fc6fedabecdef',
        'trn_vanillasugarItem',
        false,
        'Vanilla Sugar',
        'Vanillezucker',
        'Sucre vanillé',
        'Zucchero vanigliato',
        'Azúcar vainillado',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '34567890-0079-542c-9009-2fd7fedabecdef',
        'trn_vanillaItem',
        false,
        'Vanilla',
        'Vanille',
        'Vanille',
        'Vaniglia',
        'Vainilla',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-118a-543d-900a-3fe8fedabecdef',
        'trn_candiedorangeItem',
        false,
        'Candied Orange Peel',
        'Orangeat',
        "Écorce d'orange confite",
        "Scorza d'arancia candita",
        "Cáscara de naranja confitada",
        'de',
        true,
        db,
      );

      await insertTranslation(
        '56789012-229b-544e-900b-4fe9fedabecdef',
        'trn_pizzaItem',
        false,
        'Pizza',
        'Pizza',
        'Pizza',
        'Pizza',
        'Pizza',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '67890123-33ac-545f-900c-5ffa0fedabecdef',
        'trn_ramenItem',
        false,
        'Ramen Noodles',
        'Ramen Nudeln',
        'Nouilles Ramen',
        'Ramen',
        'Fideos Ramen',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '78901234-44bd-5470-900d-60fb1fedabecdef',
        'trn_hamItem',
        false,
        'Ham',
        'Schinken',
        'Jambon',
        'Prosciutto',
        'Jamón',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '89012345-55ce-5481-900e-71fc2fedabecdef',
        'trn_yeastItem',
        false,
        'Yeast',
        'Hefe',
        'Levure',
        'Lievito',
        'Levadura',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'eaac073e-443d-465e-a99a-47d1617298ef',
        'trn_bananaItem',
        false,
        'Bananas',
        'Bananen',
        'Bananes',
        'Bananas',
        'Bananas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b58a1cad-1839-489f-b016-80a4b3f22b5c',
        'trn_milligrammUnit',
        false,
        'Milligram',
        'Milligramm',
        'Milligrammes',
        'Milligrammi',
        'Miligramos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '5fb46847-8808-4e8b-b5b9-66122f073dde',
        'trn_gramUnit',
        false,
        'Gram',
        'Gramm',
        'Grammes',
        'Grammi',
        'Gramos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f568323a-b38f-40f2-bd63-eafac86fcfce',
        'trn_boxUnit',
        false,
        'Box',
        'Schachtel',
        'Boîte',
        'Scatola',
        'Caja',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'aa4aa22a-2dd1-4f9d-9cc7-f9b03b0af3e6',
        'trn_bottleUnit',
        false,
        'Bottle',
        'Flasche',
        'Bouteille',
        'Bottiglia',
        'Botella',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '12345678-9012-4cde-f123-456789abcdef',
        'trn_jarUnit',
        false,
        'Jar',
        'Glas',
        'Bocal',
        'Barattolo',
        'Tarro',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23456789-0123-4def-0123-56789abcdef0',
        'trn_bagUnit',
        false,
        'Bag',
        'Beutel',
        'Sac',
        'Sacchetto',
        'Bolsa',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '4de2b0a1-2f6e-4a39-8c77-31f6e7db0b6a',
        'trn_tubeUnit',
        false,
        'Tube',
        'Tube',
        'Tube',
        'Tubo',
        'Tubo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '45678901-2345-4f01-2345-789abcdef012',
        'trn_packageUnit',
        false,
        'Package',
        'Packung',
        'Paquet',
        'Pacchetto',
        'Paquete',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '5a3a8f0a-8d7f-4b64-9b3b-9d7d36e4c0f1',
        'trn_onionItem',
        false,
        'Onions',
        'Zwiebeln',
        'Oignons',
        'Cipollas',
        'Cebollas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7c9a1b2d-3e4f-4a56-8b7c-1d2e3f4a5b6c',
        'trn_limeItem',
        false,
        'Limes',
        'Limetten',
        'Citrons verts',
        'Limas',
        'Limes',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a1b2c3d4-5678-49ab-9cde-0f1a2b3c4d5e',
        'trn_grapeItem',
        false,
        'Grapes',
        'Weintrauben',
        'Raisins',
        'Uva',
        'Uvas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd6e5f4a3-b2c1-4d0e-9f8a-7b6c5d4e3f2a',
        'trn_pearItem',
        false,
        'Pears',
        'Birnen',
        'Poires',
        'Pera',
        'Pera',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'e1f2a3b4-c5d6-47e8-9f01-2a3b4c5d6e7f',
        'trn_plumItem',
        false,
        'Plums',
        'Pflaumen',
        'Prunes',
        'Prugne',
        'Ciruelas',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'dfd048cc-2625-488f-8434-a7b9aa1174fa',
        'trn_deleteItemTitle',
        true,
        'Delete Item',
        'Artikel löschen',
        'Supprimer l\'article',
        'Elimina l\'articolo',
        'Eliminar artículo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '662e42fc-2a40-4129-991a-48dc70c9439c',
        'trn_deleteItemConfirm',
        true,
        'Do you really want to delete this item?',
        'Möchtest Du den Artikel wirklich löschen?',
        'Veux tu vraiment supprimer cet article?',
        'Vuoi davvero eliminare questo articolo?',
        '¿Quieres realmente eliminar este artículo?',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '33a885f6-b6b6-481b-95b4-5a35b9100467',
        'trn_cancel',
        true,
        'Cancel',
        'Abbrechen',
        'Annuler',
        'Annulla',
        'Cancelar',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '35d37c7b-d71f-419a-9275-797d5d04f3ce',
        'trn_delete',
        true,
        'Delete',
        'Löschen',
        'Supprimer',
        'Eliminare',
        'Eliminar',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '70d4a8aa-b472-4baf-b865-d5669fbaf7dd',
        'trn_editSuppliesListTxt',
        true,
        'Edit Supplies List Name or Image:',
        'Namen und/oder Bild bearbeiten:',
        'Modifier le nom ou/et l\'image:',
        'Modifica il nome o/e l\'immagine:',
        'Editar el nombre o/e la imagen:',
        'de',
        true,
        db,
      );

      // Quantity-related translations
      await insertTranslation(
        'f1a2b3c4-d5e6-4f67-890a-b1c2d3e4f5a7',
        'trn_customQuantity',
        true,
        'Custom Quantity',
        'Eigene Menge',
        'Quantité personnalisée',
        'Quantità personalizzata',
        'Cantidad personalizada',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f2a3b4c5-e6d7-4f68-890b-b2c3d4e5f6a8',
        'trn_unit',
        true,
        'Unit',
        'Einheit',
        'Unité',
        'Unità',
        'Unidad',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f3a4b5c6-d7e8-4f69-890c-b3c4d5e6f7a9',
        'trn_packageQuantity',
        true,
        'Package Quantity',
        'Packungsmenge',
        'Quantité par paquet',
        'Quantità per pacchetto',
        'Cantidad por paquete',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f4a5b6c7-e8d9-4f70-890d-b4c5d6e7f8b0',
        'trn_packageUnit',
        true,
        'Package Unit',
        'Packungseinheit',
        'Unité par paquet',
        'Unità per pacchetto',
        'Unidad por paquete',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f5a6b7c8-d9e0-4f71-890e-b5c6d7e8f9b1',
        'trn_totalQuantity',
        true,
        'Total Quantity',
        'Gesamtmenge',
        'Quantité totale',
        'Quantità totale',
        'Cantidad total',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f6b7c8d9-e0f1-4f72-890f-b6c7d8e9f0b2',
        'trn_quantity',
        true,
        'Quantity',
        'Menge',
        'Quantité',
        'Quantità',
        'Cantidad',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f7b8c9d0-e1f2-4f73-890f-b7c8d9e0f1b2',
        'trn_basicDetails',
        true,
        'Basic Details',
        'Grundlegende Details',
        'Détails de base',
        'Dettagli di base',
        'Detalles básicos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f8b9c0d1-e2f3-4f74-8910-b8c9d0e1f2b3',
        'trn_takePhoto',
        true,
        'Take Photo',
        'Foto aufnehmen',
        'Prendre une photo',
        'Scatta foto',
        'Tomar foto',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f9b0c1d2-e3f4-4f75-8911-b9c0d1e2f3b4',
        'trn_selectDate',
        true,
        'Select Date',
        'Datum auswählen',
        'Sélectionner la date',
        'Seleziona data',
        'Seleccionar fecha',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f0b1c2d3-e4f5-4f76-8912-b0c1d2e3f4b5',
        'trn_moreDetails',
        true,
        'More Details',
        'Weitere Details',
        'Plus de détails',
        'Più dettagli',
        'Más detalles',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '2c019be2-cf16-4ab1-932b-4cc420719ae9',
        'trn_expDate',
        true,
        'Expiration Date',
        'Ablaufdatum (MHD)',
        'Date d\'expiration',
        'Data di scadenza',
        'Fecha de caducidad',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a1b2c3d4-e5f6-4g7h-8i9j-k0l1m2n3o4p5',
        'trn_noValidDateFound',
        true,
        'No valid expiration date found in the image.',
        'Kein gültiges Ablaufdatum im Bild gefunden.',
        'Aucune date d\'expiration valide trouvée dans l\'image.',
        'Nessuna data di scadenza valida trovata nell\'immagine.',
        'No se encontró una fecha de caducidad válida en la imagen.',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7f62cbee-c5f7-4a13-9e4e-0d0f10b4e540',
        'trn_processingImage',
        true,
        'Processing image...',
        'Verarbeite Bild...',
        'Traitement de l\'image...',
        'Elaborazione dell\'immagine...',
        'Procesando imagen...',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7f62cbee-c5f7-4a13-9e4e-0d0f10b4e541',
        'trn_errorProcessingImage',
        true,
        'Error processing image',
        'Fehler bei der Bildverarbeitung',
        'Erreur lors du traitement de l\'image',
        'Errore durante l\'elaborazione dell\'immagine',
        'Error al procesar la imagen',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '7f62cbee-c5f7-4a13-9e4e-0d0f10b4e542',
        'trn_alignDateText',
        true,
        'Position expiration date within frame',
        'Ablaufdatum im Rahmen positionieren',
        'Positionner la date d\'expiration dans le cadre',
        'Posizionare la data di scadenza nel riquadro',
        'Posicionar la fecha de caducidad dentro del marco',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd4649647-d150-44c5-9169-5001b1f4287c',
        'trn_itemSaved',
        true,
        'Item saved',
        'Artikel gespeichert',
        'Article enregistré',
        'Articolo salvato',
        'Artículo guardado',
        'de',
        true,
        db,
      );

      // Coach marks
      await insertTranslation(
        '2a1b9d7c-4ef5-4f38-9a2b-2c6d7e8f9a01',
        'trn_hintLongPress',
        true,
        'Tip: Long press to edit',
        'Tipp: Lange drücken, um zu bearbeiten',
        'Astuce : Appui long pour modifier',
        'Suggerimento: pressione prolungata per modificare',
        'Consejo: pulsación larga para editar',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '3b2cae8d-5f06-4a49-ab3c-3d7e8f9a0b12',
        'trn_gotIt',
        true,
        'Got it',
        'Verstanden',
        "C'est noté",
        'Capito',
        'Entendido',
        'de',
        true,
        db,
      );
      await insertTranslation(
        '8c1d2e3f-4a5b-6c7d-8e9f-0a1b2c3d4e5f',
        'trn_hintSwipeDelete',
        true,
        'Swipe left to delete',
        'Zum Löschen nach links wischen',
        'Balayez vers la gauche pour supprimer',
        'Scorri a sinistra per eliminare',
        'Desliza a la izquierda para eliminar',
        'de',
        true,
        db,
      );
      await insertTranslation(
        'a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6d',
        'trn_hintScanExp',
        true,
        'Use the camera to scan the expiration date',
        'Kamera nutzen, um das MHD zu scannen',
        "Utilisez la caméra pour scanner la date de péremption",
        'Usa la fotocamera per scansionare la data di scadenza',
        'Usa la cámara para escanear la fecha de caducidad',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'a8dc7ebe-5035-4935-a0de-91a195022073',
        'trn_errorSavingItem',
        true,
        'Error saving item',
        'Fehler beim Speichern des Artikels',
        'Erreur lors de l\'enregistrement de l\'article',
        'Errore durante il salvataggio dell\'articolo',
        'Error al guardar el artículo',
        'de',
        true,
        db,
      );

      // Add transfer-related translations
      await insertTranslation(
        '9eb56f5b-27a3-42f3-b449-f32e15d3a8c9',
        'trn_transferTitle',
        true,
        'Transfer Data',
        'Daten übertragen',
        'Transférer les données',
        'Trasferisci dati',
        'Transferir datos',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '5006b61e-18e9-4127-97d6-e7d4929fd90f',
        'trn_transferConfirm',
        true,
        'Do you want to transfer all your articles and images to another device?',
        'Möchtest Du alle Deine Artikel und Bilder auf ein anderes Gerät übertragen?',
        'Tu veux transférer tous tes articles et tes photos sur un autre appareil ?',
        'Volete trasferire tutti i vostri articoli e le vostre immagini su un altro dispositivo?',
        '¿Quieres transferir todos tus artículos e imágenes a otro dispositivo?',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '6e777389-cee7-44fa-9516-c31a1b5ddb9b',
        'trn_yes',
        true,
        'Yes',
        'Ja',
        'Oui',
        'Sì',
        'Sí',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '6f363fa4-699c-4c26-a88c-640ffbf4de37',
        'trn_cancelBtn',
        true,
        'Cancel',
        'Abbrechen',
        'Annuler',
        'Annulla',
        'Cancelar',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '6aaa7368-aa15-4165-92b4-6ee84dc68d28',
        'trn_selectDeviceType',
        true,
        'Select new device type',
        'Neuen Gerätetyp auswählen',
        'Sélectionner le nouveau type de périphérique',
        'Seleziona il nuovo tipo di dispositivo',
        'Seleccionar el nuevo tipo de dispositivo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '13b518dc-b4f2-4c2a-9043-6243a5d8a5da',
        'trn_scanQRCode',
        true,
        'Scan QR Code',
        'QR-Code scannen',
        'Scanner le code QR',
        'Scansiona il codice QR',
        'Escanear código QR',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b39017ae-8fc6-43d3-935c-2380bc5b969a',
        'trn_scanInstructions',
        true,
        'Scan the QR code with the camera of the new device. The current status is transferred. Existing data on the new device will be overwritten.',
        'Scanne den QR-Code mit der Kamera des neuen Gerätes. Es wird der aktuelle Stand übertragen. Auf dem neuen Gerät vorhandene Daten werden dabei überschrieben.',
        'Scanne le code QR avec la camera du nouvel appareil.  L\'état actuel est transféré. Les données présentes sur le nouvel appareil sont alors écrasées.',
        'Scansiona il codice QR con la fotocamera del nuovo dispositivo. Lo stato attuale viene trasferito. I dati esistenti sul nuovo dispositivo verranno sovrascritti.',
        'Escanea el código QR con la cámara del nuevo dispositivo. Se transfiere el estado actual. Los datos existentes en el nuevo dispositivo se sobrescribirán.',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '3a557138-0e18-4ef8-9805-8409f2501f97',
        'trn_close',
        true,
        'Close',
        'Schließen',
        'Fermer',
        'Chiudere',
        'Cerrar',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'fd8094c6-2487-4cf2-afb6-013091c10d53',
        'trn_importTitle',
        true,
        'Import Data from other device',
        'Daten von anderem Gerät importieren',
        'Importer les données d\'un autre appareil',
        'Importare dati da un altro dispositivo',
        'Importar datos de otro dispositivo',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '23cebee0-b57c-4abf-a3ac-c085d992c4d4',
        'trn_importConfirm',
        true,
        'Do you want to now import all your articles and images? CAUTION: Existing data will be overwritten!',
        'Möchtest Du jetzt alle Artikel und Bilder importieren? ACHTUNG: Vorhandene Daten werden dabei überschrieben!',
        'Tu veux importer tous les articles et toutes les images maintenant ? ATTENTION : Les données existantes sont alors écrasées !',
        'Volete importare subito tutti gli articoli e le immagini? ATTENZIONE: i dati esistenti verranno sovrascritti!',
        '¿Desea importar ahora todos los artículos e imágenes? ATENCIÓN: ¡Los datos existentes se sobrescribirán!',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'f84cac52-b324-409a-8ae4-52ca78699e2c',
        'trn_editItemName',
        true,
        'Edit Item Name',
        'Artikelname ändern',
        'Nom modifier',
        'Cambiar nombre',
        'Cambiar nombre',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '3ab7f8f4-98ba-4a93-bb13-efb56a9a31b2',
        'trn_itemName',
        true,
        'Item Name',
        'Artikelname',
        'Nom',
        'Nombre',
        'Nombre',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'd3467f1f-d230-4c35-9e3b-e4450e1bd839',
        'trn_deleteListTitle',
        true,
        'Delete Location',
        'Ort löschen',
        'Supprimer le lieu',
        'Elimina luogo',
        'Eliminar lugar',
        'de',
        true,
        db,
      );

      await insertTranslation(
        'b2a5adf6-3528-408e-add5-9511b25e46ff',
        'trn_deleteListConfirm',
        true,
        'Are you sure you want to delete this location?',
        'Soll dieser Ort wirklich gelöscht werden?',
        'Voulez-vous vraiment supprimer ce lieu ?',
        'Vuoi davvero eliminare questo luogo?',
        '¿Quieres eliminar este lugar?',
        'de',
        true,
        db,
      );

      await insertTranslation(
        '6e43a261-1793-490e-b02b-3a6c282c6e3e',
        'trn_deleteListItemsWarning',
        true,
        'All items in this location will be deleted. This action cannot be undone.',
        'Alle Artikel in diesem Lagerort werden gelöscht. Diese Aktion kann nicht rückgängig gemacht werden.',
        'Tous les articles de ce lieu seront supprimés. Cette action ne peut pas être annulée.',
        'Tutti gli articoli di questo luogo verranno eliminati. Questa azione non può essere annullata.',
        'Todos los artículos de este lugar se eliminarán. Esta acción no se puede deshacer.',
        'de',
        true,
        db,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Translation>> getAllTranslations() async {
    final translations = await _dbTranslations.getAllTranslations();
    return translations.map((map) => Translation.fromMap(map)).toList();
  }

  Future<List<Translation>> getDeletedTranslations() async {
    final translations = await _dbTranslations.getDeletedTranslations();
    return translations.map((map) => Translation.fromMap(map)).toList();
  }

  Future<void> deleteTranslation(String uuid) async {
    await _dbTranslations.deleteTranslation(uuid);
  }

  Future<void> restoreTranslation(String uuid) async {
    await _dbTranslations.restoreTranslation(uuid);
  }

  Future<void> updateTranslation(
    String trnId,
    String newText,
    String locale,
  ) async {
    final dbTranslations = DBTranslations();
    await dbTranslations.updateTranslation(trnId, newText, locale);
  }
}
