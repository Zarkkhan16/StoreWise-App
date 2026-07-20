class NameConverter {
  static final Map<String, String> _umlautMap = {
    // German
    'ä': 'ae',
    'ö': 'oe',
    'ü': 'ue',
    'Ä': 'Ae',
    'Ö': 'Oe',
    'Ü': 'Ue',
    'ß': 'ss',

    // French
    'à': 'a',
    'â': 'a',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ù': 'u',
    'û': 'u',
    'ÿ': 'y',
    'À': 'A',
    'Â': 'A',
    'Ç': 'C',
    'É': 'E',
    'È': 'E',
    'Ê': 'E',
    'Ë': 'E',
    'Î': 'I',
    'Ï': 'I',
    'Ô': 'O',
    'Ù': 'U',
    'Û': 'U',
    'Ÿ': 'Y',

    // Spanish
    'á': 'a',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ñ': 'n',
    'Á': 'A',
    'Í': 'I',
    'Ó': 'O',
    'Ú': 'U',
    'Ñ': 'N',

    // Other common special characters
    'æ': 'ae',
    'œ': 'oe',
    'Æ': 'AE',
    'Œ': 'OE',
  };

  /// Converts a name to a standardized format for items
  static String convertToItemName(String input) {
    return _convertName(input, 'Item');
  }

  /// Converts a name to a standardized format for categories
  static String convertToCategoryName(String input) {
    return _convertName(input, 'LocCatName');
  }

  /// Internal helper method that handles the actual conversion
  static String _convertName(String input, String suffix) {
    // Replace special characters
    String formatted = input;
    _umlautMap.forEach((specialChar, replacement) {
      formatted = formatted.replaceAll(specialChar, replacement);
    });

    // Remove remaining special characters and spaces
    formatted = formatted
        .trim()
        .replaceAll(RegExp(r'[^\w\s]'), '') // Remove special characters
        .replaceAll(' ', ''); // Remove spaces completely

    return '${formatted}$suffix';
  }
}
