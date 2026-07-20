// import 'package:intl/intl.dart';
//
// /// Helper class for parsing expiration dates from OCR text
// class ExpirationDateParser {
//   /// Common expiration date formats with their regex patterns
//   static final List<_DatePattern> _patterns = [
//     // Full dates with day (DD.MM.YYYY, DD.MM.YY)
//     // These patterns now explicitly capture just the date part
//     _DatePattern(RegExp(r'(\d{1,2})\.(\d{1,2})\.(\d{4})'), ['dd.MM.yyyy']),
//     _DatePattern(RegExp(r'(\d{1,2})\.(\d{1,2})\.(\d{2})'), ['dd.MM.yy']),
//
//     // Dates with extra suffixes (e.g., "06.06.2005.351" - ignore the .351 part)
//     _DatePattern(RegExp(r'(\d{1,2})\.(\d{1,2})\.(\d{4})\.\d+'), ['dd.MM.yyyy']),
//     _DatePattern(RegExp(r'(\d{1,2})\.(\d{1,2})\.(\d{2})\.\d+'), ['dd.MM.yy']),
//
//     // Month and year only (most common for expiry dates)
//     _DatePattern(RegExp(r'(\d{1,2})\.(\d{4})'), ['MM.yyyy'], hasDay: false),
//     _DatePattern(RegExp(r'(\d{1,2})\.(\d{2})'), ['MM.yy'], hasDay: false),
//
//     // Alternative separators
//     // IMPORTANT: DD/MM format listed FIRST to prioritize European date format (common for expiration dates)
//     // This ensures "12/01/27" is parsed as December 1, 2027 (DD/MM/YY) not January 12, 2027 (MM/DD/YY)
//     _DatePattern(RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})'), ['dd/MM/yyyy', 'MM/dd/yyyy']),
//     _DatePattern(RegExp(r'(\d{1,2})/(\d{1,2})/(\d{2})'), ['dd/MM/yy', 'MM/dd/yy']),
//     _DatePattern(RegExp(r'(\d{1,2})-(\d{1,2})-(\d{4})'), ['dd-MM-yyyy']),
//     _DatePattern(RegExp(r'(\d{1,2})-(\d{1,2})-(\d{2})'), ['dd-MM-yy']),
//
//     // Month/Year with various separators
//     _DatePattern(RegExp(r'(\d{1,2})/(\d{4})'), ['MM/yyyy'], hasDay: false),
//     _DatePattern(RegExp(r'(\d{1,2})/(\d{2})'), ['MM/yy'], hasDay: false),
//     _DatePattern(RegExp(r'(\d{1,2})-(\d{4})'), ['MM-yyyy'], hasDay: false),
//     _DatePattern(RegExp(r'(\d{1,2})-(\d{2})'), ['MM-yy'], hasDay: false),
//
//     // Space-separated dates
//     _DatePattern(RegExp(r'(\d{1,2})\s+(\d{4})'), ['MM yyyy'], hasDay: false),
//     _DatePattern(RegExp(r'(\d{1,2})\s+(\d{2})'), ['MM yy'], hasDay: false),
//
//     // Year-Month format (YYYY-MM, YYYY.MM, YYYY/MM) - common in some regions
//     _DatePattern(RegExp(r'(\d{4})-(\d{1,2})'), ['yyyy-MM'], hasDay: false, isYearFirst: true),
//     _DatePattern(RegExp(r'(\d{4})\.(\d{1,2})'), ['yyyy.MM'], hasDay: false, isYearFirst: true),
//     _DatePattern(RegExp(r'(\d{4})/(\d{1,2})'), ['yyyy/MM'], hasDay: false, isYearFirst: true),
//     _DatePattern(RegExp(r'(\d{2})-(\d{1,2})'), ['yy-MM'], hasDay: false, isYearFirst: true),
//   ];
//
//   /// Parse a date from OCR text
//   static DateTime? parse(String text) {
//     if (text.isEmpty) return null;
//
//     String cleaned = _normalizeSpaces(text.trim());
//
//     // Strategy 1: Remove common date prefixes (EXP:, LOT:, Ch.-B.:, Verwendbar bis:, etc.)
//     // Handle various prefix patterns found in real-world labels
//     String withoutPrefix = cleaned;
//
//     // Remove common prefixes with colons or separators
//     withoutPrefix = withoutPrefix.replaceFirst(
//       RegExp(r'^(EXP|LOT|L|MFG|MHD|Ch\.-B\.|Ch\.-No\.|Verwendbar bis|Art\.-Nr\.|Batch|BATCH)[:\s.]*\s*', caseSensitive: false),
//       '',
//     );
//
//     // Remove alphanumeric prefix followed by separator (e.g., "L11.02.26" -> "02.26")
//     if (withoutPrefix == cleaned) {
//       withoutPrefix = cleaned.replaceFirst(RegExp(r'^[A-Za-z0-9]+[\s:.,]*'), '');
//     }
//
//     if (withoutPrefix != cleaned && withoutPrefix.isNotEmpty) {
//       DateTime? result = _tryParsing(withoutPrefix);
//       if (result != null) return result;
//     }
//
//     // Strategy 2: Fix OCR and remove prefix (handles "Lii" -> "L11" then remove prefix)
//     String ocrFixed = _fixOCRCharacters(cleaned);
//     String ocrFixedWithoutPrefix = ocrFixed.replaceFirst(RegExp(r'^[A-Za-z0-9]+[\s:.,]*'), '');
//     if (ocrFixedWithoutPrefix != cleaned && ocrFixedWithoutPrefix.isNotEmpty) {
//       DateTime? result = _tryParsing(ocrFixedWithoutPrefix);
//       if (result != null) return result;
//     }
//
//     // Strategy 3: Try original text with patterns that handle letter prefixes
//     DateTime? result = _tryParsing(cleaned);
//     if (result != null) return result;
//
//     // Strategy 4: Fix common OCR misreadings and try again
//     if (ocrFixed != cleaned) {
//       result = _tryParsing(ocrFixed);
//       if (result != null) return result;
//     }
//
//     // Strategy 5: Remove ALL non-date characters (keep only digits and separators)
//     String onlyDateChars = cleaned.replaceAll(RegExp(r'[^\d.\-/\s]'), '').trim();
//     // Remove leading separators (dots, slashes, dashes, spaces) that might be left after removing letters
//     onlyDateChars = onlyDateChars.replaceFirst(RegExp(r'^[.\-/\s]+'), '');
//     if (onlyDateChars != cleaned && onlyDateChars.isNotEmpty) {
//       result = _tryParsing(onlyDateChars);
//       if (result != null) return result;
//     }
//
//     // Strategy 6: Fix OCR characters and extract only date parts
//     String ocrFixedOnlyDate = _fixOCRCharacters(cleaned).replaceAll(RegExp(r'[^\d.\-/\s]'), '').trim();
//     ocrFixedOnlyDate = ocrFixedOnlyDate.replaceFirst(RegExp(r'^[.\-/\s]+'), '');
//     if (ocrFixedOnlyDate != cleaned && ocrFixedOnlyDate.isNotEmpty) {
//       result = _tryParsing(ocrFixedOnlyDate);
//       if (result != null) return result;
//     }
//
//     // Strategy 7: Handle dates with trailing numbers/suffixes (e.g., "06.06.2005.351")
//     // Remove trailing numbers after a complete date pattern
//     String withoutSuffix = cleaned.replaceAll(RegExp(r'\.(\d{3,})$'), ''); // Remove trailing .XXX
//     withoutSuffix = withoutSuffix.replaceAll(RegExp(r'\.(\d+)$'), ''); // Remove any trailing .numbers
//     if (withoutSuffix != cleaned && withoutSuffix.isNotEmpty) {
//       result = _tryParsing(withoutSuffix);
//       if (result != null) return result;
//     }
//
//     // Strategy 8: Fix OCR and remove suffix
//     String ocrFixedWithoutSuffix = _fixOCRCharacters(cleaned).replaceAll(RegExp(r'\.(\d{3,})$'), '');
//     ocrFixedWithoutSuffix = ocrFixedWithoutSuffix.replaceAll(RegExp(r'\.(\d+)$'), '');
//     if (ocrFixedWithoutSuffix != cleaned && ocrFixedWithoutSuffix.isNotEmpty) {
//       result = _tryParsing(ocrFixedWithoutSuffix);
//       if (result != null) return result;
//     }
//
//     // Strategy 9: Extract date patterns from mixed alphanumeric strings
//     // Handles cases like "L918359 3 07:39" or "L5 022 A04 20:42"
//     // Look for date-like patterns (DD.MM.YYYY, MM.YYYY, etc.) within the text
//     List<RegExp> datePatterns = [
//       RegExp(r'\d{1,2}\.\d{1,2}\.\d{4}'), // DD.MM.YYYY
//       RegExp(r'\d{1,2}\.\d{1,2}\.\d{2}'), // DD.MM.YY
//       RegExp(r'\d{1,2}\.\d{4}'), // MM.YYYY
//       RegExp(r'\d{1,2}\.\d{2}'), // MM.YY
//       RegExp(r'\d{4}-\d{1,2}'), // YYYY-MM
//       RegExp(r'\d{1,2}/\d{1,2}/\d{4}'), // DD/MM/YYYY
//       RegExp(r'\d{1,2}/\d{1,2}/\d{2}'), // DD/MM/YY
//       RegExp(r'\d{1,2}-\d{4}'), // MM-YYYY
//       RegExp(r'\d{1,2}\s+\d{4}'), // MM YYYY
//     ];
//
//     for (var pattern in datePatterns) {
//       final match = pattern.firstMatch(cleaned);
//       if (match != null) {
//         String extractedDate = match.group(0)!;
//         result = _tryParsing(extractedDate);
//         if (result != null) return result;
//       }
//     }
//
//     // Strategy 10: Fix OCR and extract date patterns
//     String ocrFixedForExtraction = _fixOCRCharacters(cleaned);
//     for (var pattern in datePatterns) {
//       final match = pattern.firstMatch(ocrFixedForExtraction);
//       if (match != null) {
//         String extractedDate = match.group(0)!;
//         result = _tryParsing(extractedDate);
//         if (result != null) return result;
//       }
//     }
//
//     return null;
//   }
//
//   /// Normalize spaces around separators (e.g., "02. 26" -> "02.26")
//   static String _normalizeSpaces(String text) {
//     return text
//         .replaceAll(RegExp(r'\s*\.\s*'), '.')
//         .replaceAll(RegExp(r'\s*/\s*'), '/')
//         .replaceAll(RegExp(r'\s*-\s*'), '-')
//         .trim();
//   }
//
//   /// Fix common OCR character misreadings
//   static String _fixOCRCharacters(String text) {
//     String fixed = text;
//
//     // Remove punctuation that OCR might add (but keep dots, slashes, dashes, spaces for dates)
//     fixed = fixed.replaceAll(RegExp(r'[%,;]'), '');
//
//     // Replace commas with dots or spaces (common OCR artifact)
//     fixed = fixed.replaceAll(',', '.');
//
//     // Fix 'O' (letter O) → '0' (zero) when in numeric context
//     // Match O followed by digit, or digit followed by O, or O between digits
//     fixed = fixed.replaceAllMapped(RegExp(r'O(?=\d)|(?<=\d)O|(?<=\d)O(?=\d)'), (match) => '0');
//
//     // Fix 'i' or 'I' → '1' when in numeric/alphanumeric context
//     // Special case: "Lii" or similar patterns at start should become "11" or "1"
//     // This handles cases like "Lii.02.26" which should be "11.02.26" or "1.02.26"
//
//     // First, handle "Lii" pattern at the start (common OCR error for "11" or "1")
//     // Pattern: Letter followed by multiple i's before a separator
//     // This handles "Lii.02.26" -> "11.02.26" (most common: 2 i's = 11)
//     fixed = fixed.replaceAllMapped(RegExp(r'^([A-Za-z])[iI]{2,}(?=[.\s,\d])'), (match) {
//       // Convert "Lii" -> "11", "Liii" -> "111", etc.
//       // Most common case is "Lii" which should be "11" for dates like "11.02.26"
//       String iis = match.group(0)!.substring(1); // Get the i's part (after the letter)
//       String ones = List.filled(iis.length, '1').join('');
//       return ones; // Return just the ones, drop the letter
//     });
//
//     // Handle single "Li" -> "1" (less common but possible)
//     fixed = fixed.replaceAllMapped(RegExp(r'^([A-Za-z])[iI](?=[.\s,\d])'), (match) {
//       return '1'; // Single i after letter becomes "1"
//     });
//
//     // Match i/I that appears after a letter and before a separator or digit (middle of text)
//     fixed = fixed.replaceAllMapped(RegExp(r'(?<=[A-Za-z])[iI]+(?=[.\s,\d])'), (match) {
//       return List.filled(match.group(0)!.length, '1').join('');
//     });
//     // Match i/I followed by digit, or digit followed by i/I
//     fixed = fixed.replaceAllMapped(RegExp(r'[iI](?=\d)|(?<=\d)[iI]'), (match) => '1');
//
//     // Fix 'l' (lowercase L) → '1' when in numeric context
//     fixed = fixed.replaceAllMapped(RegExp(r'l(?=\d)|(?<=\d)l'), (match) => '1');
//
//     // Fix 'S' → '5' when in numeric context
//     fixed = fixed.replaceAllMapped(RegExp(r'S(?=\d)|(?<=\d)S'), (match) => '5');
//
//     // Fix 'Z' → '2' when in numeric context
//     fixed = fixed.replaceAllMapped(RegExp(r'Z(?=\d)|(?<=\d)Z'), (match) => '2');
//
//     return fixed.trim();
//   }
//
//   static DateTime? _tryParsing(String text) {
//     // Try all patterns
//     for (var pattern in _patterns) {
//       final match = pattern.regex.firstMatch(text);
//       if (match == null) continue;
//
//       // Use capture groups directly to build clean date string
//       String dateStr = _buildDateString(match, pattern.isYearFirst);
//
//       // Debug: Log the date string being parsed
//       if (dateStr.contains('.') || dateStr.contains('/') || dateStr.contains('-')) {
//         List<String> parts = dateStr.split(RegExp(r'[.\-/\s]'));
//         if (parts.length >= 3) {
//           int? firstNum = int.tryParse(parts[0]);
//           if (firstNum != null && firstNum > 12 && !pattern.isYearFirst) {
//             print('[DateParser] Parsing date with day > 12: $dateStr (first part: $firstNum)');
//           }
//         }
//       }
//
//       DateTime? parsed = _parseWithFormats(dateStr, pattern.formats, pattern.hasDay, pattern.isYearFirst);
//       if (parsed != null) {
//         // Debug: Log successful parse
//         if (parsed.day == 1 && dateStr.split(RegExp(r'[.\-/\s]')).length >= 3 && !pattern.isYearFirst) {
//           List<String> parts = dateStr.split(RegExp(r'[.\-/\s]'));
//           int? firstNum = int.tryParse(parts[0]);
//           if (firstNum != null && firstNum > 1) {
//             print('[DateParser] WARNING: Parsed day=1 but first part was $firstNum for date: $dateStr');
//           }
//         }
//         return parsed;
//       }
//     }
//
//     return null;
//   }
//
//   static String _buildDateString(RegExpMatch match, bool isYearFirst) {
//     // Always build from capture groups to avoid letter prefixes
//     if (match.groupCount >= 2) {
//       String separator = _getSeparator(match.group(0)!);
//
//       if (match.groupCount == 3) {
//         // Three parts: DD.MM.YY or MM.DD.YY or YYYY.MM.DD
//         if (isYearFirst) {
//           // YYYY-MM format: group1=year, group2=month
//           return '${match.group(1)}$separator${match.group(2)}';
//         } else {
//           // DD.MM.YY or MM.DD.YY format
//           return '${match.group(1)}$separator${match.group(2)}$separator${match.group(3)}';
//         }
//       } else if (match.groupCount == 2) {
//         // Two parts: MM.YY, MM.YYYY, or YYYY.MM
//         if (isYearFirst) {
//           // YYYY-MM format: group1=year, group2=month
//           return '${match.group(1)}$separator${match.group(2)}';
//         } else {
//           // MM.YY or MM.YYYY format
//           return '${match.group(1)}$separator${match.group(2)}';
//         }
//       }
//     }
//
//     // Fallback to full match (shouldn't happen with proper regex)
//     return match.group(0)!;
//   }
//
//   static DateTime? _parseWithFormats(String dateStr, List<String> formats, bool hasDay, [bool isYearFirst = false]) {
//     // Split to check the numbers
//     List<String> parts = dateStr.split(RegExp(r'[.\-/\s]'));
//
//     // For 2-part dates without day
//     if (!hasDay && parts.length == 2) {
//       int? firstNum = int.tryParse(parts[0]);
//       int? secondNum = int.tryParse(parts[1]);
//
//       // If it's year-first format (YYYY-MM), the first number is the year
//       if (isYearFirst) {
//         // YYYY-MM format: firstNum=year, secondNum=month
//         // No need to reorder formats, just use as-is
//         if (firstNum != null && firstNum >= 1900 && firstNum <= 2100 &&
//             secondNum != null && secondNum >= 1 && secondNum <= 12) {
//           // Valid year-first format, proceed with parsing
//         }
//       } else {
//         // MM.YY format: prioritize MM.YY when first number <= 12
//         // This handles cases like "02.26" which should be February 2026, not day 2 of month 26
//         if (firstNum != null && firstNum <= 12 && secondNum != null && secondNum < 100) {
//           // Try MM.YY formats first
//           List<String> mmYyFormats = formats.where((f) => f.startsWith('MM')).toList();
//           List<String> otherFormats = formats.where((f) => !f.startsWith('MM')).toList();
//           formats = [...mmYyFormats, ...otherFormats];
//         }
//       }
//     }
//
//     // CRITICAL FIX for Android: Prioritize DD/MM format over MM/DD for ambiguous dates
//     // This fixes cases like "12/01/27" which should be December 1, 2027 (DD/MM/YY)
//     // not January 12, 2027 (MM/DD/YY) or January 1, 2027
//     if (hasDay && parts.length >= 3) {
//       int? firstNum = int.tryParse(parts[0]);
//       int? secondNum = int.tryParse(parts[1]);
//
//       // Smart format prioritization for expiration dates
//       // This is especially important for Android where OCR might be less accurate
//       if (firstNum != null && secondNum != null) {
//         // If both numbers are <= 12, it's ambiguous
//         if (firstNum <= 12 && secondNum <= 12) {
//           // Special case: If first number is 12 (December) and second is 1-12,
//           // it's more likely MM/DD format (e.g., "12/01/27" = December 1, 2027)
//           // This is common for expiration dates
//           if (firstNum == 12 && secondNum <= 12) {
//             // Prioritize MM/DD format for "12/XX/YY" patterns
//             List<String> mmDdFormats = formats.where((f) => f.startsWith('MM') && f.contains('dd')).toList();
//             List<String> ddMmFormats = formats.where((f) => f.startsWith('dd')).toList();
//             List<String> otherFormats = formats.where((f) => !f.startsWith('dd') && !(f.startsWith('MM') && f.contains('dd'))).toList();
//             formats = [...mmDdFormats, ...ddMmFormats, ...otherFormats];
//           } else {
//             // For other ambiguous cases, prioritize DD/MM (European format)
//             List<String> ddMmFormats = formats.where((f) => f.startsWith('dd')).toList();
//             List<String> mmDdFormats = formats.where((f) => f.startsWith('MM') && f.contains('dd')).toList();
//             List<String> otherFormats = formats.where((f) => !f.startsWith('dd') && !(f.startsWith('MM') && f.contains('dd'))).toList();
//             formats = [...ddMmFormats, ...mmDdFormats, ...otherFormats];
//           }
//         }
//         // If first number > 12, it MUST be day (DD/MM format)
//         else if (firstNum > 12) {
//           // Only try DD/MM formats
//           formats = formats.where((f) => f.startsWith('dd')).toList();
//         }
//         // If second number > 12, it MUST be day in MM/DD format
//         // But if second > 12, it can't be month, so first must be month (MM/DD)
//         else if (secondNum > 12) {
//           // Only try MM/DD formats
//           formats = formats.where((f) => f.startsWith('MM') && f.contains('dd')).toList();
//         }
//       }
//     }
//
//     // CRITICAL FIX: For dates where first number > 12, manually parse DD/MM format
//     // This prevents DateFormat from incorrectly parsing "20.09.2025" as day=1
//     print('[DateParser] _parseWithFormats called with: dateStr="$dateStr", hasDay=$hasDay, parts=$parts');
//
//     if (hasDay && parts.length >= 3) {
//       int? firstNum = int.tryParse(parts[0]);
//       int? secondNum = int.tryParse(parts[1]);
//       int? thirdNum = int.tryParse(parts[2]);
//
//       print('[DateParser] Checking manual parse: firstNum=$firstNum, secondNum=$secondNum, thirdNum=$thirdNum');
//
//       // If first number > 12, it MUST be day in DD/MM format
//       if (firstNum != null && firstNum > 12 && secondNum != null && secondNum <= 12 && thirdNum != null) {
//         print('[DateParser] ✓ Conditions met for manual parse (firstNum=$firstNum > 12)');
//
//         // Manually construct the date to avoid DateFormat parsing issues
//         int year = thirdNum;
//         if (year < 100) {
//           year = year < 50 ? year + 2000 : year + 1900;
//         }
//
//         print('[DateParser] Manual parse: year=$year, month=$secondNum, day=$firstNum');
//
//         // Validate the date
//         if (secondNum >= 1 && secondNum <= 12 && firstNum >= 1 && firstNum <= 31) {
//           try {
//             DateTime manualParsed = DateTime(year, secondNum, firstNum);
//             // Validate it's a valid date (e.g., not Feb 30)
//             if (manualParsed.year == year && manualParsed.month == secondNum && manualParsed.day == firstNum) {
//               print('[DateParser] ✓✓✓ Manual parse SUCCESS: "$dateStr" → ${firstNum}.${secondNum}.${year}');
//               return manualParsed;
//             } else {
//               print('[DateParser] Manual parse validation failed: expected ${firstNum}.${secondNum}.${year}, got ${manualParsed.day}.${manualParsed.month}.${manualParsed.year}');
//             }
//           } catch (e) {
//             print('[DateParser] Manual parse exception for "$dateStr": $e');
//           }
//         } else {
//           print('[DateParser] Manual parse skipped: invalid ranges (month=$secondNum, day=$firstNum)');
//         }
//       } else {
//         print('[DateParser] Manual parse conditions not met: firstNum=$firstNum, secondNum=$secondNum, thirdNum=$thirdNum');
//       }
//     } else {
//       print('[DateParser] Manual parse skipped: hasDay=$hasDay, parts.length=${parts.length}');
//     }
//
//     for (String format in formats) {
//       final bool formatHasDayToken = format.contains('dd');
//       final bool formatHasMonthToken = format.contains('MM');
//
//       try {
//         DateTime parsed = DateFormat(format).parse(dateStr);
//
//         // DEBUG: Log parsing attempt
//         print('[DateParser] Attempting format "$format" on "$dateStr" → parsed: ${parsed.day}.${parsed.month}.${parsed.year}');
//
//         // Validate month and day ranges
//         if (parsed.month < 1 || parsed.month > 12) {
//           print('[DateParser] Rejecting: invalid month ${parsed.month}');
//           continue;
//         }
//         if (hasDay && (parsed.day < 1 || parsed.day > 31)) {
//           print('[DateParser] Rejecting: invalid day ${parsed.day}');
//           continue;
//         }
//
//         // CRITICAL VALIDATION: Ensure parsed values match the expected format
//         // This prevents "12/01/27" from being parsed as January 1st instead of December 1st
//         // And ensures "23.04.25" is parsed as day=23, not day=1
//         if (hasDay && parts.length >= 3) {
//           int? firstNum = int.tryParse(parts[0]);
//           int? secondNum = int.tryParse(parts[1]);
//
//           if (firstNum != null && secondNum != null) {
//             // If format is DD/MM: firstNum = day, secondNum = month
//             if (format.startsWith('dd') || format.contains('dd') && format.indexOf('dd') < format.indexOf('MM')) {
//               // DD/MM format: "23.04.25" means day=23, month=04, year=25
//               // CRITICAL: Validate that parsed day matches firstNum exactly
//               // This prevents "23" from being incorrectly parsed as "1"
//
//               // CRITICAL CHECK: If firstNum > 12, it MUST be day, so reject if parsed.day != firstNum
//               if (firstNum > 12) {
//                 if (parsed.day != firstNum) {
//                   print('[DateParser] CRITICAL REJECTION: First part ($firstNum) > 12 must be day, but parsed.day=${parsed.day} for date: $dateStr');
//                   continue;
//                 }
//                 if (parsed.month != secondNum) {
//                   print('[DateParser] CRITICAL REJECTION: First part ($firstNum) > 12, but parsed.month (${parsed.month}) != second part ($secondNum) for date: $dateStr');
//                   continue;
//                 }
//               } else {
//                 // For firstNum <= 12, still validate but it might be ambiguous
//                 if (parsed.month != secondNum) {
//                   print('[DateParser] Rejecting DD/MM format: parsed month (${parsed.month}) != second part ($secondNum) for date: $dateStr');
//                   continue;
//                 }
//                 if (parsed.day != firstNum) {
//                   print('[DateParser] Rejecting DD/MM format: parsed day (${parsed.day}) != first part ($firstNum) for date: $dateStr');
//                   continue;
//                 }
//               }
//             }
//             // If format is MM/DD and first number > 12, it's invalid (can't be month)
//             else if (format.startsWith('MM')) {
//               // MM/DD format: firstNum = month, secondNum = day
//               if (firstNum > 12) {
//                 print('[DateParser] Rejecting MM/DD format: first part ($firstNum) > 12 cannot be month');
//                 continue;
//               }
//               if (parsed.month != firstNum) {
//                 print('[DateParser] Rejecting MM/DD format: parsed month (${parsed.month}) != first part ($firstNum)');
//                 continue;
//               }
//               if (parsed.day != secondNum) {
//                 print('[DateParser] Rejecting MM/DD format: parsed day (${parsed.day}) != second part ($secondNum)');
//                 continue;
//               }
//             }
//           }
//         }
//
//         // Additional validation for DD.MM format (European)
//         // If first part > 12, it must be day, so format must start with 'dd'
//         if (parts.length >= 2 && formatHasMonthToken) {
//           int? firstNum = int.tryParse(parts[0]);
//           int? secondNum = int.tryParse(parts[1]);
//
//           // If first number > 12, it can't be month
//           if (firstNum != null && firstNum > 12 && format.startsWith('MM')) {
//             continue;
//           }
//
//           // If second number > 12, it can't be month
//           if (secondNum != null &&
//               secondNum > 12 &&
//               formatHasDayToken &&
//               format.indexOf('MM') > format.indexOf('dd')) {
//             continue;
//           }
//         }
//
//         // Fix 2-digit years
//         if (format.contains('yy') && !format.contains('yyyy')) {
//           int year = parsed.year;
//           if (year < 100) {
//             year = year < 50 ? year + 2000 : year + 1900;
//             parsed = DateTime(year, parsed.month, hasDay ? parsed.day : 1);
//           }
//         }
//
//         // If format doesn't include day, set to first day of month
//         // BUT: Only do this if we actually have a format without day
//         // If we have 3 parts in the date string, we should have a day value
//         if (!hasDay) {
//           // Safety check: if we have 3 parts, we should have parsed a day
//           // This prevents accidentally using a month/year-only format when we have a full date
//           if (parts.length >= 3) {
//             print('[DateParser] WARNING: Format has no day but date string has 3 parts: $dateStr');
//             // Try to extract day from parts if possible
//             int? dayFromParts = int.tryParse(parts[0]);
//             if (dayFromParts != null && dayFromParts >= 1 && dayFromParts <= 31) {
//               // Use the day from parts instead of defaulting to 1
//               parsed = DateTime(parsed.year, parsed.month, dayFromParts);
//               print('[DateParser] Using day from parts: $dayFromParts instead of default 1');
//             } else {
//               parsed = DateTime(parsed.year, parsed.month, 1);
//             }
//           } else {
//             parsed = DateTime(parsed.year, parsed.month, 1);
//           }
//         }
//
//         return parsed;
//       } catch (e) {
//         continue;
//       }
//     }
//
//     return null;
//   }
//
//   static String _getSeparator(String text) {
//     if (text.contains('.')) return '.';
//     if (text.contains('/')) return '/';
//     if (text.contains('-')) return '-';
//     if (text.contains(' ')) return ' ';
//     return '.';
//   }
//
//   /// Helper method to clean common OCR artifacts from date text
//   static String cleanOCRText(String text) {
//     return text
//         .trim()
//     // Remove common prefixes like "EXP:", "L", "LOT", etc.
//         .replaceFirst(RegExp(r'^(EXP|LOT|L|MFG|MHD)[:\s.]*', caseSensitive: false), '')
//     // Remove any leading non-digit characters before the date
//         .replaceFirst(RegExp(r'^[A-Za-z]+[\s:.]*'), '')
//         .trim();
//   }
// }
//
// /// Internal class to hold pattern information
// class _DatePattern {
//   final RegExp regex;
//   final List<String> formats;
//   final bool hasDay;
//   final bool isYearFirst; // For YYYY-MM format
//
//   _DatePattern(this.regex, this.formats, {this.hasDay = true, this.isYearFirst = false});
// }
import 'package:intl/intl.dart';

/// Helper class for parsing expiration dates from OCR text
class ExpirationDateParser  {
  /// Parse a date from OCR text
  static DateTime? parse(String text) {
    if (text.isEmpty) return null;

    String cleaned = _normalizeSpaces(text.trim());

    // Try multiple strategies in order
    List<String> candidates = [
      cleaned,
      _removeCommonPrefixes(cleaned),
      _fixOCRCharacters(cleaned),
      _fixOCRCharacters(_removeCommonPrefixes(cleaned)),
      _extractOnlyDateChars(cleaned),
      _extractOnlyDateChars(_fixOCRCharacters(cleaned)),
      _removeTrailingSuffix(cleaned),
      _removeTrailingSuffix(_fixOCRCharacters(cleaned)),
    ];

    // Also try extracting date patterns from mixed strings
    candidates.addAll(_extractDatePatterns(cleaned));
    candidates.addAll(_extractDatePatterns(_fixOCRCharacters(cleaned)));

    // Try parsing each candidate
    for (String candidate in candidates) {
      if (candidate.isEmpty) continue;
      DateTime? result = _tryParsing(candidate);
      if (result != null) return result;
    }

    return null;
  }

  /// Normalize spaces around separators
  static String _normalizeSpaces(String text) {
    return text
        .replaceAll(RegExp(r'\s*\.\s*'), '.')
        .replaceAll(RegExp(r'\s*/\s*'), '/')
        .replaceAll(RegExp(r'\s*-\s*'), '-')
        .trim();
  }

  /// Remove prefixes OR remove first alphabet if it's stuck to date (e.g. L11.02.2026)
  static String _removeCommonPrefixes(String text) {
    // Remove known prefixes
    text = text.replaceFirst(
      RegExp(r'^(EXP|LOT|MFG|MHD|Ch\.-B\.|Ch\.-No\.|Verwendbar bis|Batch|BATCH)[:\s.]*\s*',
          caseSensitive: false),
      '',
    );

    // Remove leading single alphabet like "L11.02.2026"
    text = text.replaceFirst(RegExp(r'^[A-Za-z](?=\d)'), '');

    // Remove "L." or "L:" or "L "
    text = text.replaceFirst(RegExp(r'^[A-Za-z][\s:.,]+'), '');

    return text.trim();
  }

  /// Fix common OCR character misreadings
  static String _fixOCRCharacters(String text) {
    String fixed = text;

    fixed = fixed.replaceAll(RegExp(r'[%,;]'), '');
    fixed = fixed.replaceAll(',', '.');

    fixed = fixed.replaceAllMapped(
        RegExp(r'O(?=\d)|(?<=\d)O|(?<=\d)O(?=\d)'),
            (m) => '0'
    );

    fixed = fixed.replaceAllMapped(
        RegExp(r'^([A-Za-z])[iI]{2,}(?=[.\s,\d])'),
            (m) => List.filled(m.group(0)!.length - 1, '1').join('')
    );
    fixed = fixed.replaceAllMapped(
        RegExp(r'^([A-Za-z])[iI](?=[.\s,\d])'),
            (m) => '1'
    );

    fixed = fixed.replaceAllMapped(
        RegExp(r'(?<=[A-Za-z])[iI]+(?=[.\s,\d])'),
            (m) => List.filled(m.group(0)!.length, '1').join('')
    );
    fixed = fixed.replaceAllMapped(
        RegExp(r'[iI](?=\d)|(?<=\d)[iI]'),
            (m) => '1'
    );

    fixed = fixed.replaceAllMapped(RegExp(r'l(?=\d)|(?<=\d)l'), (m) => '1');
    fixed = fixed.replaceAllMapped(RegExp(r'S(?=\d)|(?<=\d)S'), (m) => '5');
    fixed = fixed.replaceAllMapped(RegExp(r'Z(?=\d)|(?<=\d)Z'), (m) => '2');

    return fixed.trim();
  }

  /// Extract only date characters (digits and separators)
  static String _extractOnlyDateChars(String text) {
    return text
        .replaceAll(RegExp(r'[^\d.\-/\s]'), '')
        .replaceFirst(RegExp(r'^[.\-/\s]+'), '')
        .trim();
  }

  /// Remove trailing suffixes like .351 in "06.06.2005.351"
  static String _removeTrailingSuffix(String text) {
    return text
        .replaceAll(RegExp(r'\.(\d{3,})$'), '')
        .replaceAll(RegExp(r'\.(\d+)$'), '')
        .trim();
  }

  /// Extract date-like patterns from mixed strings
  static List<String> _extractDatePatterns(String text) {
    List<RegExp> patterns = [
      RegExp(r'\d{1,2}\.\d{1,2}\.\d{4}'),
      RegExp(r'\d{1,2}\.\d{1,2}\.\d{2}'),
      RegExp(r'\d{1,2}\.\d{4}'),
      RegExp(r'\d{1,2}\.\d{2}'),
      RegExp(r'\d{4}-\d{1,2}'),
      RegExp(r'\d{1,2}/\d{1,2}/\d{4}'),
      RegExp(r'\d{1,2}/\d{1,2}/\d{2}'),
      RegExp(r'\d{1,2}-\d{4}'),
      RegExp(r'\d{1,2}\s+\d{4}'),
    ];

    List<String> results = [];
    for (var pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        results.add(match.group(0)!);
      }
    }
    return results;
  }

  /// Core parsing logic - tries to parse a clean date string
  static DateTime? _tryParsing(String text) {
    List<String> parts = text.split(RegExp(r'[.\-/\s]')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty || parts.length < 2) return null;

    List<int?> numbers = parts.map((p) => int.tryParse(p)).toList();
    if (numbers.any((n) => n == null)) return null;

    List<int> nums = numbers.cast<int>();
    String separator = _getSeparator(text);

    if (nums.length == 2) {
      return _parseTwoPartDate(nums, separator);
    } else if (nums.length >= 3) {
      return _parseThreePartDate(nums, separator);
    }

    return null;
  }

  /// Parse dates with 2 parts (MM.YY or YYYY.MM)
  static DateTime? _parseTwoPartDate(List<int> nums, String separator) {
    int first = nums[0];
    int second = nums[1];

    if (first >= 1900 && first <= 2100 && second >= 1 && second <= 12) {
      return DateTime(first, second, 1);
    }

    if (first >= 1 && first <= 12) {
      int year = second;
      if (year < 100) {
        year = year < 50 ? year + 2000 : year + 1900;
      }
      if (year >= 1900 && year <= 2100) {
        return DateTime(year, first, 1);
      }
    }

    return null;
  }

  /// Parse dates with 3 parts (DD.MM.YYYY or MM.DD.YYYY)
  static DateTime? _parseThreePartDate(List<int> nums, String separator) {
    int first = nums[0];
    int second = nums[1];
    int third = nums[2];

    if (third < 100) {
      third = third < 50 ? third + 2000 : third + 1900;
    }

    if (third < 1900 || third > 2100) return null;

    if (first > 12) {
      if (second >= 1 && second <= 12) {
        return _createValidDate(third, second, first);
      }
      return null;
    }

    if (second > 12) {
      if (first >= 1 && first <= 12) {
        return _createValidDate(third, first, second);
      }
      return null;
    }

    // BOTH <= 12 → ambiguous → prefer DD.MM (European)
    DateTime? ddmm = _createValidDate(third, second, first);
    DateTime? mmdd = _createValidDate(third, first, second);

    if (ddmm != null && mmdd != null) {
      DateTime now = DateTime.now();

      bool ddFuture = ddmm.isAfter(now);
      bool mmFuture = mmdd.isAfter(now);

      if (ddFuture && !mmFuture) return ddmm;
      if (mmFuture && !ddFuture) return mmdd;

      return ddmm; // default
    }

    return ddmm ?? mmdd;
  }

  static DateTime? _createValidDate(int year, int month, int day) {
    if (month < 1 || month > 12) return null;
    if (day < 1 || day > 31) return null;

    try {
      DateTime d = DateTime(year, month, day);
      if (d.year == year && d.month == month && d.day == day) return d;
    } catch (_) {}

    return null;
  }

  static String _getSeparator(String text) {
    if (text.contains('.')) return '.';
    if (text.contains('/')) return '/';
    if (text.contains('-')) return '-';
    if (text.contains(' ')) return ' ';
    return '.';
  }

  static String cleanOCRText(String text) {
    return text
        .trim()
        .replaceFirst(RegExp(r'^(EXP|LOT|L|MFG|MHD)[:\s.]*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^[A-Za-z]+[\s:.]*'), '')
        .trim();
  }
}
