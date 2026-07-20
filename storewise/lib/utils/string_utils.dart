import 'name_converter.dart';

class StringUtils {
  static String formatCategoryName(String input) {
    return NameConverter.convertToCategoryName(input);
  }
}
