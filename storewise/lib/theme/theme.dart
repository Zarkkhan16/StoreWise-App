import 'package:flutter/material.dart';
import '../models/loc_categories_model.dart';

// App-wide color constants
class AppColorConstants {
  // Primary colors
  static const Color scaffoldBackground = Color.fromARGB(255, 211, 193, 155); // Beige
  static const Color appBarBackground = Color.fromARGB(255, 211, 193, 155); // Beige
  static const Color appBarForeground = Color.fromARGB(255, 76, 76, 76); // Dark grey
  static const Color textPrimary = Color.fromARGB(255, 76, 76, 76); // Dark grey
  static const Color seedColor = Color.fromARGB(255, 1, 93, 24); // Dark green
  
  // Green colors
  static const Color greenSelected = Color(0xFF2aa640);
  static const Color greenUnselected = Color(0xFF4f8759);
  static const Color greenSuccess = Color(0xFF8DBD8C);
  static const Color greenFocusedBorder = Color.fromARGB(255, 33, 83, 36);
  static const Color greenEnabledBorder = Color.fromARGB(255, 20, 41, 25);
  static const Color greenShade200 = Color(0xFFC8E6C9);
  static const Color greenShade700 = Color(0xFF388E3C);
  static const Color greenShade900 = Color(0xFF1B5E20);
  
  // Standard colors
  static const Color white = Colors.white;
  static const Color whiteSemiTransparent = Color.fromARGB(80, 255, 255, 255); // Colors.white.withAlpha(80)
  static const Color white70 = Colors.white70;
  static const Color white90 = Color.fromARGB(230, 255, 255, 255); // Colors.white.withOpacity(0.9)
  
  static const Color black = Colors.black;
  static const Color black26 = Colors.black26;
  static const Color black45 = Colors.black45;
  static const Color black54 = Colors.black54;
  static const Color black87 = Colors.black87;
  static const Color black50Opacity = Color.fromRGBO(0, 0, 0, 0.5);
  static const Color black55Opacity = Color.fromRGBO(0, 0, 0, 0.55);
  static const Color black20Opacity = Color.fromRGBO(0, 0, 0, 0.2);
  static const Color black90Opacity = Color.fromRGBO(0, 0, 0, 0.9);
  static const Color black95Opacity = Color.fromRGBO(0, 0, 0, 0.95);
  
  static const Color red = Colors.red;
  static const Color blue = Colors.blue;
  static const Color green = Colors.green;
  static const Color grey = Colors.grey;
  static const Color transparent = Colors.transparent;
  
  // Semi-transparent colors
  static const Color white20Opacity = Color.fromRGBO(255, 255, 255, 0.2);
}

// Color definitions for different buttons
class AppColors {
  static const Map<String, Color> predefinedListColors = {
    'deepFreezerLocCatName': Color(0xFFEDB183), // Orange-beige
    'pantryLocCatName': Color(0xFF6AA069), // Green
    'fridgeLocCatName': Color(0xFFDF9B6D), // Light Brown
    'addSuppliesListBtn': Color(0xFF8DBD8C), // Button für "Neue Liste"
    'saveBtn': Color.fromARGB(255, 198, 105, 44), //Save Button
    'cameraBtn': Color.fromARGB(255, 40, 153, 100),
    'galleryBtn': Color.fromARGB(255, 57, 126, 90),
    'addItemBtn': Color(0xFF8DBD8C),
  };

  static const List<Color> userDefinedColors = [
    Color(0xFF8DBD8C), // Green
    Color.fromARGB(255, 63, 107, 63), // Dark Green
    Color.fromARGB(255, 77, 152, 100), // Purple
    Color.fromARGB(255, 219, 117, 92), // Indigo
    Color(0xFFFFAB91), // Peach
    Color.fromARGB(255, 179, 116, 45), // Yellow
    Color.fromARGB(255, 225, 119, 89), // Soft Purple
    Color.fromARGB(255, 255, 160, 122), // Light Salmon
    Color.fromARGB(255, 93, 168, 93), // Light Green
    Color.fromARGB(255, 181, 155, 132), // Peach Puff
    // Warmer blue/teal tones to fit app palette
    Color(0xFF6EA7B2), // Warm muted blue
    Color(0xFF7FB9B1), // Soft aqua/seafoam
    Color(0xFF5FA79A), // Warm teal
    Color(0xFF6CB3A4), // Sage teal
    Color(0xFF7DBFB2), // Pastel teal
    Color(0xFF5C8FA0), // Desaturated blue
  ];

  // 🔹 Farbzuweisung basierend auf Kategorie-Name statt UUID
  static Color getColorForCategory(LocationCategory category) {
    if (predefinedListColors.containsKey(category.name)) {
      return predefinedListColors[category.name]!;
    }

    // If the category has a color_index, use it
    if (category.colorIndex != null) {
      return userDefinedColors[category.colorIndex! % userDefinedColors.length];
    }

    // Fall back to name-based calculation if no color_index is set
    int hash = category.name.hashCode;
    int index = hash % userDefinedColors.length;
    return userDefinedColors[index];
  }
}

Color getColorForList(String listName) {
  // Falls die Liste vordefiniert ist, verwende die feste Farbe
  if (AppColors.predefinedListColors.containsKey(listName)) {
    return AppColors.predefinedListColors[listName]!;
  }

  // Falls die Liste vom Nutzer erstellt wurde, berechne eine Farbe
  int hash = listName.hashCode;
  int index = hash % AppColors.userDefinedColors.length;
  return AppColors.userDefinedColors[index];
}

// Text style definitions
class AppTextStyles {
  // Style for button text
  static TextStyle buttonText = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w500,
    color: AppColorConstants.white,
  );

  // Style for welcome message
  static TextStyle getWelcomeText(BuildContext context) => TextStyle(
    fontSize: 18,
    color: AppColorConstants.textPrimary, // Always use dark grey, regardless of theme
  );

  static TextStyle bottomSheetTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: AppColorConstants.white,
  );

  static TextStyle inputLabel = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColorConstants.black87,
  );

  static TextStyle buttonTextSmall = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColorConstants.white,
  );
}

class AppInputStyles {
  static const double fieldHeight = 56.0;
  static const double borderRadius = 4.0;
  static const int fieldOpacity = 95;

  static InputDecoration getInputDecoration(
    BuildContext context,
    String label,
  ) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTextStyles.inputLabel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      filled: true,
      fillColor: AppColorConstants.whiteSemiTransparent,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide:
            Theme.of(context).inputDecorationTheme.enabledBorder!.borderSide,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide:
            Theme.of(context).inputDecorationTheme.focusedBorder!.borderSide,
      ),
    );
  }

  static BoxDecoration getContainerDecoration(
    BuildContext context,
    bool hasFocus,
  ) {
    return BoxDecoration(
      color: AppColorConstants.whiteSemiTransparent,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color:
            hasFocus
                ? Theme.of(
                  context,
                ).inputDecorationTheme.focusedBorder!.borderSide.color
                : Theme.of(
                  context,
                ).inputDecorationTheme.enabledBorder!.borderSide.color,
        width:
            hasFocus
                ? Theme.of(
                  context,
                ).inputDecorationTheme.focusedBorder!.borderSide.width
                : Theme.of(
                  context,
                ).inputDecorationTheme.enabledBorder!.borderSide.width,
      ),
    );
  }
}

// Button style definitions
class AppButtonStyles {
  // 🔹 Einheitliche Button-Größen
  static const double largeButtonHeight = 100; // Vorratslisten-Buttons
  static const double smallButtonHeight = 50; // Kamera, Galerie, Speichern
  static const double wideButtonHeight = 60; // Speichern-Button
  static const double wideButtonWidth = double.infinity; // Volle Breite

  // 🔹 Einheitlicher Gradient-Button für alle Buttons
  static Widget createGradientButton({
    required Color baseColor,
    required Widget child,
    required VoidCallback onPressed,
    double? width,
    double? height,
  }) {
    final hsl = HSLColor.fromColor(baseColor);
    final lighterColor =
        hsl.withLightness((hsl.lightness + 0.1).clamp(0.0, 1.0)).toColor();
    final evenLighterColor =
        hsl.withLightness((hsl.lightness + 0.2).clamp(0.0, 1.0)).toColor();

    return SizedBox(
      width: width ?? wideButtonWidth, // Standard: volle Breite
      height: height ?? smallButtonHeight, // Standard: kleine Höhe
      child: _GradientButton(
        baseColor: baseColor,
        lighterColor: lighterColor,
        evenLighterColor: evenLighterColor,
        onPressed: onPressed,
        child: child,
      ),
    );
  }
}

class _GradientButton extends StatefulWidget {
  final Color baseColor;
  final Color lighterColor;
  final Color evenLighterColor;
  final VoidCallback onPressed;
  final Widget child;

  const _GradientButton({
    required this.baseColor,
    required this.lighterColor,
    required this.evenLighterColor,
    required this.onPressed,
    required this.child,
  });

  @override
  State<_GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<_GradientButton> {
  bool isPressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        boxShadow:
            isPressed
                ? [
                  BoxShadow(
                    color: AppColorConstants.white20Opacity,
                    offset: Offset(0, 0),
                    blurRadius: 0,
                    spreadRadius: 1,
                  ),
                ]
                : [
                  BoxShadow(
                    color: AppColorConstants.black50Opacity,
                    offset: Offset(4, 4),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
      ),
      child: Material(
        color: AppColorConstants.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTapDown: (_) => setState(() => isPressed = true),
          onTapUp: (_) => setState(() => isPressed = false),
          onTapCancel: () => setState(() => isPressed = false),
          onTap: widget.onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  isPressed ? widget.lighterColor : widget.baseColor,
                  isPressed ? widget.evenLighterColor : widget.lighterColor,
                ],
              ),
              border: Border.all(
                color:
                    isPressed
                        ? AppColorConstants.black20Opacity // Visible when pressed
                        : AppColorConstants.transparent, // Invisible when not pressed
                width: 1,
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class AppContainerStyles {
  static BoxDecoration bottomSheetDecoration(BuildContext context) {
    return BoxDecoration(
      color:
          AppColors
              .predefinedListColors['addSuppliesListBtn'], // Always use green, regardless of theme
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    );
  }
}

class AppDialogStyles {
  static DialogThemeData getDialogTheme(BuildContext context) {
    return DialogThemeData(
      backgroundColor: AppColorConstants.scaffoldBackground,
      surfaceTintColor: AppColorConstants.scaffoldBackground,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColorConstants.textPrimary,
      ),
      contentTextStyle: TextStyle(
        fontSize: 16,
        color: AppColorConstants.textPrimary,
      ),
    );
  }

  static ButtonStyle getDialogButtonStyle(BuildContext context) {
    return TextButton.styleFrom(
      foregroundColor: AppColorConstants.textPrimary,
      textStyle: AppTextStyles.buttonTextSmall.copyWith(
        color: AppColorConstants.textPrimary,
      ),
    );
  }
}

// Theme configurations
final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  pageTransitionsTheme: PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    },
  ),
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColorConstants.seedColor,
    brightness: Brightness.light,
  ).copyWith(brightness: Brightness.light),
  scaffoldBackgroundColor: AppColorConstants.scaffoldBackground,
  // AppBar theme
  appBarTheme: AppBarTheme(
    backgroundColor: AppColorConstants.appBarBackground,
    foregroundColor: AppColorConstants.appBarForeground,
    elevation: 0,
  ),
  // BottomNavigationBar theme
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: AppColorConstants.scaffoldBackground,
    selectedItemColor: AppColorConstants.greenSelected,
    unselectedItemColor: AppColorConstants.greenUnselected,
  ),
  // custom input field styles
  inputDecorationTheme: InputDecorationTheme(
    labelStyle: TextStyle(color: AppColorConstants.textPrimary),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: AppColorConstants.greenFocusedBorder,
        width: 2.0,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: AppColorConstants.greenEnabledBorder,
        width: 1.5,
      ),
    ),
  ),
  // Custom text selection colors
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: AppColorConstants.greenShade700,
    selectionColor: AppColorConstants.greenShade200,
    selectionHandleColor: AppColorConstants.greenShade900,
  ),
  // Dialog theme
  dialogTheme: DialogThemeData(
    backgroundColor: AppColorConstants.scaffoldBackground,
    surfaceTintColor: AppColorConstants.scaffoldBackground,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  ),
);

final ThemeData darkTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light, // Force light mode appearance
  pageTransitionsTheme: PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    },
  ),
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColorConstants.seedColor,
    brightness: Brightness.light,
  ).copyWith(brightness: Brightness.light),
  scaffoldBackgroundColor: AppColorConstants.scaffoldBackground,
  // AppBar theme
  appBarTheme: AppBarTheme(
    backgroundColor: AppColorConstants.appBarBackground,
    foregroundColor: AppColorConstants.appBarForeground,
    elevation: 0,
  ),
  // BottomNavigationBar theme
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: AppColorConstants.scaffoldBackground,
    selectedItemColor: AppColorConstants.greenSelected,
    unselectedItemColor: AppColorConstants.greenUnselected,
  ),
  // custom input field styles
  inputDecorationTheme: InputDecorationTheme(
    labelStyle: TextStyle(color: AppColorConstants.textPrimary),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: AppColorConstants.greenFocusedBorder,
        width: 2.0,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: AppColorConstants.greenEnabledBorder,
        width: 1.5,
      ),
    ),
  ),
  // Custom text selection colors
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: AppColorConstants.greenShade700,
    selectionColor: AppColorConstants.greenShade200,
    selectionHandleColor: AppColorConstants.greenShade900,
  ),
  // Dialog theme
  dialogTheme: DialogThemeData(
    backgroundColor: AppColorConstants.scaffoldBackground,
    surfaceTintColor: AppColorConstants.scaffoldBackground,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  ),
  // Force all text to use light mode colors
  textTheme: TextTheme(
    bodyLarge: TextStyle(color: AppColorConstants.textPrimary),
    bodyMedium: TextStyle(color: AppColorConstants.textPrimary),
    bodySmall: TextStyle(color: AppColorConstants.textPrimary),
    titleLarge: TextStyle(color: AppColorConstants.textPrimary),
    titleMedium: TextStyle(color: AppColorConstants.textPrimary),
    titleSmall: TextStyle(color: AppColorConstants.textPrimary),
  ),
);
