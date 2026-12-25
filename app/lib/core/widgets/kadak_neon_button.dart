// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../animations/kadak_motion_tokens.dart';
import '../theme/design_tokens.dart';
import '../theme/kadak_theme.dart';

/// v3.8.0 contrast suraksha: gradient end ko tab tak gehra (ya halka)
/// karo jab tak onAccent text >= 4.5:1 na ho jaye — har theme mein
/// neon button ka label padha jayega, andaz se nahi.
Color kadakNeonShade(Color c, Color onAccent) =>
    kadakReadableShade(c, onAccent);

/// v3.4.0 neon button system (reference: glowing gradient pills).
/// 7 variants, sab character tokens se rang lete hain.
enum KadakNeonButtonVariant {
  solidGradient,
  neonOutline,
  glass,
  softGradient,
  minimal,
  floating,
  premiumCta,

  /// Destructive action (delete/clear) — neon-lime nahi, laal chetaavni.
  danger,
}

class KadakNeonButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final KadakNeonButtonVariant variant;
  final bool loading;

  const KadakNeonButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = KadakNeonButtonVariant.solidGradient,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onPressed != null && !loading;
    // CODEX QA: safed text halke gradient end (pink/cyan/sky) par AA
    // fail tha (2.1–3.0:1). Safed text ho toh gradient ko gehra karo
    // taaki har character par ≥4.5:1 rahe; gehra text (lime/silver
    // dark) par original gradient hi sahi hai.
    Color shade(Color c) => kadakNeonShade(c, t.onAccent);
    final gradient = LinearGradient(
      colors: [shade(t.gradientStart), shade(t.gradientEnd)],
    );
    final (bg, fg, border) = switch (variant) {
      KadakNeonButtonVariant.solidGradient ||
      KadakNeonButtonVariant.premiumCta ||
      KadakNeonButtonVariant.floating => (null, t.onAccent, null),
      KadakNeonButtonVariant.neonOutline => (
        Colors.transparent,
        t.textPrimary,
        t.glowColor,
      ),
      KadakNeonButtonVariant.glass => (
        t.glassTint,
        t.textPrimary,
        t.glassBorder,
      ),
      KadakNeonButtonVariant.softGradient => (null, t.onAccent, null),
      KadakNeonButtonVariant.minimal => (Colors.transparent, t.primary, null),
      KadakNeonButtonVariant.danger => (null, Colors.white, null),
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.5,
        duration: KadakMotion.duration(context, KadakMotion.msFast),
        curve: KadakMotion.glassReveal,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(999),
            child: Ink(
              decoration: BoxDecoration(
                gradient: bg == null
                    ? (variant == KadakNeonButtonVariant.danger
                          ? LinearGradient(
                              colors: [
                                kadakNeonShade(t.danger, Colors.white),
                                kadakNeonShade(
                                  Color.lerp(t.danger, Colors.black, 0.25)!,
                                  Colors.white,
                                ),
                              ],
                            )
                          : variant == KadakNeonButtonVariant.softGradient
                          ? LinearGradient(
                              colors: [
                                shade(t.gradientStart).withValues(alpha: 0.85),
                                shade(t.gradientEnd).withValues(alpha: 0.85),
                              ],
                            )
                          : gradient)
                    : null,
                color: bg,
                borderRadius: BorderRadius.circular(999),
                border: border == null
                    ? null
                    : Border.all(color: border, width: 1.4),
                boxShadow: variant == KadakNeonButtonVariant.minimal
                    ? null
                    : [
                        BoxShadow(
                          color: t.glowColor.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (loading)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: fg,
                        ),
                      )
                    else if (icon != null)
                      Icon(icon, size: 20, color: fg),
                    if (loading || icon != null) const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
