part of 'main.dart';

const myWhite = Color(0xFFFFF8F2);
const myBlack = Color(0xFF001F25);
const myOrange = Color(0xFFC65000);
const myBlue = Color(0xFF557777);
const myGreen = Color(0xFF086008);
const myRed = Color(0xFF800B0B);
const myDark = Color(0xFF323232);

const lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: myOrange,
  onPrimary: myWhite,
  primaryContainer: Color(0xFFF5E3D6),
  onPrimaryContainer: myBlack,
  secondary: myBlue,
  onSecondary: myWhite,
  secondaryContainer: Color(0xFFD6F3F5),
  onSecondaryContainer: myBlack,
  tertiary: myGreen,
  onTertiary: myWhite,
  tertiaryContainer: Color(0xFF98D49B),
  onTertiaryContainer: myBlack,
  error: myRed,
  onError: myWhite,
  errorContainer: Color(0xFFFFB5B5),
  onErrorContainer: myBlack,
  surface: Color(0xFFF8FDFF),
  onSurface: myBlack,
  /*surfaceContainer: myWhite,
  surfaceContainerLow: myWhite, // card color
  surfaceContainerLowest: myWhite,
  surfaceContainerHigh: myWhite,
  surfaceContainerHighest: myWhite,*/
);

const darkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFFFC299),
  onPrimary: myBlack,
  primaryContainer: myDark,
  onPrimaryContainer: myWhite,
  secondary: Color(0xFFD6F3F5),
  onSecondary: myBlack,
  secondaryContainer: myBlue,
  onSecondaryContainer: myWhite,
  tertiary: Color(0xFF98D49B),
  onTertiary: myWhite,
  tertiaryContainer: myGreen,
  onTertiaryContainer: myWhite,
  error: Color(0xFFFFB5B5),
  onError: myBlack,
  errorContainer: myRed,
  onErrorContainer: myWhite,
  surface: Colors.black,
  onSurface: myWhite,
  surfaceContainer: myDark,
  surfaceContainerLow: myDark,
  surfaceContainerLowest: myDark,
  surfaceContainerHigh: myDark,
  surfaceContainerHighest: myDark,
);
