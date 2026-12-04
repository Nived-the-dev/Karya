import 'package:flutter/material.dart';

/// Shared semantic colors. Accent is reserved for actions and selection.
class KaryaPalette extends ThemeExtension<KaryaPalette> {
  const KaryaPalette({required this.canvas, required this.paper, required this.primary,
    required this.secondary, required this.tertiary, required this.ink,
    required this.outline, required this.muted});
  final Color canvas, paper, primary, secondary, tertiary, ink, outline, muted;
  @override
  KaryaPalette copyWith({Color? canvas, Color? paper, Color? primary, Color? secondary,
    Color? tertiary, Color? ink, Color? outline, Color? muted}) => KaryaPalette(
      canvas: canvas ?? this.canvas, paper: paper ?? this.paper,
      primary: primary ?? this.primary, secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary, ink: ink ?? this.ink,
      outline: outline ?? this.outline, muted: muted ?? this.muted);
  @override
  KaryaPalette lerp(ThemeExtension<KaryaPalette>? other, double t) {
    if (other is! KaryaPalette) return this;
    return KaryaPalette(canvas: Color.lerp(canvas,other.canvas,t)!,
      paper: Color.lerp(paper,other.paper,t)!, primary: Color.lerp(primary,other.primary,t)!,
      secondary: Color.lerp(secondary,other.secondary,t)!, tertiary: Color.lerp(tertiary,other.tertiary,t)!,
      ink: Color.lerp(ink,other.ink,t)!, outline: Color.lerp(outline,other.outline,t)!,
      muted: Color.lerp(muted,other.muted,t)!);
  }
}
const themeNames = ['Classic', 'Soft Pop', 'Monochrome', 'Forest', 'Lavender Haze'];
KaryaPalette paletteFor(int index, bool dark) {
  final accent = (dark ? const [0xFFB9C7FF,0xFFFFB2CB,0xFFD2D6DD,0xFF9DD8B6,0xFFD4BEFF]
    : const [0xFF344FA1,0xFF963B60,0xFF414957,0xFF216345,0xFF69449D])[index.clamp(0,4)];
  return KaryaPalette(canvas: Color(dark ? 0xFF000000 : 0xFFF7F8FA),
    paper: Color(dark ? 0xFF171A20 : 0xFFFFFFFF), primary: Color(accent),
    secondary: Color(dark ? 0xFF242A35 : 0xFFEDF1F8),
    tertiary: Color(dark ? 0xFF2B2932 : 0xFFF1EDF7),
    ink: Color(dark ? 0xFFF1F3F7 : 0xFF202632),
    outline: Color(dark ? 0xFF383E48 : 0xFFDDE2EA),
    muted: Color(dark ? 0xFFB5BDCA : 0xFF566173));
}
KaryaPalette look(BuildContext context) => Theme.of(context).extension<KaryaPalette>() ??
  paletteFor(0,Theme.of(context).brightness == Brightness.dark);
ThemeData neoTheme(bool dark, int personality) {
  final c = paletteFor(personality,dark);
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color:c.outline));
  final scheme = ColorScheme.fromSeed(seedColor:c.primary,
    brightness:dark ? Brightness.dark : Brightness.light).copyWith(
      primary:c.primary,onPrimary:dark ? const Color(0xFF172034) : Colors.white,
      surface:c.paper,onSurface:c.ink,onSurfaceVariant:c.muted,outline:c.outline);
  return ThemeData(useMaterial3:true,brightness:scheme.brightness,colorScheme:scheme,
    scaffoldBackgroundColor:c.canvas,extensions:[c],
    visualDensity:VisualDensity.standard,
    textTheme:TextTheme(
      headlineLarge:TextStyle(fontSize:28,fontWeight:FontWeight.w700,color:c.ink),
      headlineMedium:TextStyle(fontSize:24,fontWeight:FontWeight.w700,color:c.ink),
      titleLarge:TextStyle(fontSize:20,fontWeight:FontWeight.w600,color:c.ink),
      bodyLarge:TextStyle(fontSize:16,height:1.45,color:c.ink),
      bodyMedium:TextStyle(fontSize:14,height:1.45,color:c.ink)),
    appBarTheme:AppBarTheme(backgroundColor:c.canvas,foregroundColor:c.ink,
      centerTitle:false,scrolledUnderElevation:0,titleTextStyle:TextStyle(color:c.ink,fontSize:20,fontWeight:FontWeight.w600)),
    navigationBarTheme:NavigationBarThemeData(backgroundColor:c.paper,
      indicatorColor:c.primary.withValues(alpha:dark ? .22 : .12),height:76),
    inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:c.paper,
      border:border,enabledBorder:border,focusedBorder:border.copyWith(borderSide:BorderSide(color:c.primary,width:2)),
      contentPadding:const EdgeInsets.all(16)),
    filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(
      minimumSize:const Size(48,48),padding:const EdgeInsets.symmetric(horizontal:20,vertical:14))),
    bottomSheetTheme:BottomSheetThemeData(backgroundColor:c.paper,showDragHandle:true),
    snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating),
    dividerTheme:DividerThemeData(color:c.outline,space:1));
}
