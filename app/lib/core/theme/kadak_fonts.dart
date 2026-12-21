import 'theme_models.dart';

/// Phase 8 — bundled offline fonts.
///
/// Ye 7 font app ke andar bundle hain (SIL OFL 1.1, license
/// `assets/fonts/OFL-LICENSES.txt`, source github.com/google/fonts).
/// Sirf zaroori weight ke Latin subset hain taaki app halki rahe aur
/// pehli baar offline khulne par bhi asal font dikhe — google_fonts
/// ka runtime download inke liye bilkul nahi chalta.
///
/// Orbitron ka Reserved Font Name hai, isliye uska subset
/// `KadakOrbitron` naam se bundle hai (OFL shart).
///
/// Baaki font pasand (Montserrat, Nunito, ...) ab bhi google_fonts se
/// pehli baar internet par download hokar device par cache hoti hain;
/// Font Picker mein ye sach saaf likha hai.
const Map<FontFamilyChoice, String> kadakBundledFontFamilies = {
  FontFamilyChoice.sora: 'Sora',
  FontFamilyChoice.inter: 'Inter',
  FontFamilyChoice.plusJakartaSans: 'Plus Jakarta Sans',
  FontFamilyChoice.spaceGrotesk: 'Space Grotesk',
  FontFamilyChoice.poppins: 'Poppins',
  FontFamilyChoice.orbitron: 'KadakOrbitron',
  FontFamilyChoice.rajdhani: 'Rajdhani',
};

/// Bundled weights per choice (pubspec.yaml ke saath sync rakho).
/// Isse bhaari weight maanga jaye toh Flutter sabse paas wala
/// bundled weight uthata hai (jaise Sora w900 -> 800, uska max hi 800
/// hai; Rajdhani/Space Grotesk ka max 700 hai).
const Map<FontFamilyChoice, List<int>> kadakBundledFontWeights = {
  FontFamilyChoice.sora: [400, 700, 800],
  FontFamilyChoice.inter: [400, 600, 700, 800],
  FontFamilyChoice.plusJakartaSans: [400, 600, 700, 800],
  FontFamilyChoice.spaceGrotesk: [400, 600, 700],
  FontFamilyChoice.poppins: [400, 600, 700, 800],
  FontFamilyChoice.orbitron: [600, 700, 800, 900],
  FontFamilyChoice.rajdhani: [500, 600, 700],
};

bool kadakFontIsBundled(FontFamilyChoice choice) =>
    kadakBundledFontFamilies.containsKey(choice);

/// Bundled font ka asal family naam, warna null (download/system).
String? kadakBundledFontFamily(FontFamilyChoice choice) =>
    kadakBundledFontFamilies[choice];

/// Font Picker / Settings ke liye sach wala label.
String kadakFontAvailabilityLabel(FontFamilyChoice choice) {
  if (choice == FontFamilyChoice.system) return 'Phone ka font';
  if (kadakFontIsBundled(choice)) return 'Offline ready';
  return 'Pehli baar internet chahiye';
}
