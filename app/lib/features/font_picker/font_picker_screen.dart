// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_fonts.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/kadak_motion.dart';

/// Preview style for a font choice. Bundled 7 font (Phase 8) app ke
/// andar hain — preview bhi offline asal font mein dikhta hai. Baaki
/// google_fonts se pehli baar download hokar cache hote hain; System
/// phone ka font hai.
TextStyle fontPreviewStyle(FontFamilyChoice choice, {double size = 20}) {
  if (choice == FontFamilyChoice.system) {
    return TextStyle(fontSize: size, fontWeight: FontWeight.w700);
  }
  final bundled = kadakBundledFontFamily(choice);
  if (bundled != null) {
    return TextStyle(
      fontFamily: bundled,
      fontSize: size,
      fontWeight: FontWeight.w700,
    );
  }
  return GoogleFonts.getFont(
    choice.label,
    fontSize: size,
    fontWeight: FontWeight.w700,
  );
}

class FontPickerScreen extends ConsumerStatefulWidget {
  const FontPickerScreen({super.key});
  @override
  ConsumerState<FontPickerScreen> createState() => _FontPickerScreenState();
}

class _FontPickerScreenState extends ConsumerState<FontPickerScreen> {
  String _query = '';

  /// false = body font (poori app ka text), true = heading font
  /// (bade title). Dono asal mein laagu hote hain.
  bool _headingTarget = false;

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(settingsProvider);
    final current = _headingTarget
        ? prefs.theme.headingFont
        : prefs.theme.fontFamily;
    final fonts = FontFamilyChoice.values
        .where(
          (f) =>
              f.label.toLowerCase().contains(_query.toLowerCase()) ||
              f.styleTag.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('App Font Chuno')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KineticText(
                  'TECH KADAK',
                  style: fontPreviewStyle(current, size: 30),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_headingTarget ? 'Heading' : 'Body'} font: ${current.label} • ${current.styleTag} • ${kadakFontAvailabilityLabel(current)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.text_fields_rounded),
                      label: Text('Body Font'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.title_rounded),
                      label: Text('Heading Font'),
                    ),
                  ],
                  selected: {_headingTarget},
                  onSelectionChanged: (sel) =>
                      setState(() => _headingTarget = sel.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Font search karo… (bold, cute, gaming)',
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              itemCount: fonts.length,
              itemBuilder: (context, i) {
                final f = fonts[i];
                final selected = f == current;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SpringPress(
                    onTap: () async {
                      await ref
                          .read(settingsProvider.notifier)
                          .updateTheme(
                            _headingTarget
                                ? prefs.theme.copyWith(headingFont: f)
                                : prefs.theme.copyWith(fontFamily: f),
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${f.label} font lag gaya 🔤'),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.55),
                        border: Border.all(
                          color: selected
                              ? Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.65)
                              : Theme.of(context).dividerColor,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kadak Apps 123',
                                  style: fontPreviewStyle(f, size: 21),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${f.label} • ${f.styleTag} • ${kadakFontAvailabilityLabel(f)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_circle_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
