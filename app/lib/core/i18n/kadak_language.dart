import '../theme/theme_models.dart';

/// v3.3.0 language switch: Hindi / English / Hinglish.
/// Settings ke mukhya label, animation category aur splash tagline
/// chuni bhasha mein dikhte hain; pasand save rehti hai.
class KadakStrings {
  final KadakLanguage language;
  const KadakStrings(this.language);

  String pick(String hindi, String english, String hinglish) =>
      switch (language) {
        KadakLanguage.hindi => hindi,
        KadakLanguage.english => english,
        KadakLanguage.hinglish => hinglish,
      };

  String get languageLabel => pick('भाषा', 'Language', 'Language (Bhasha)');
  String get animationsLabel => pick(
    'एनिमेशन — हर श्रेणी में 15',
    'Animations — 15 in every category',
    'Animation — har category mein 15',
  );
  String get splashTagline => pick(
    'टेक देखो नहीं, टेक को कड़क बनाओ!',
    'Do not just watch tech, make tech Kadak!',
    'Tech dekho nahi, tech ko kadak banao!',
  );
  String get previewLabel => pick('झलक', 'Preview', 'Preview — dabaa ke dekho');
}
