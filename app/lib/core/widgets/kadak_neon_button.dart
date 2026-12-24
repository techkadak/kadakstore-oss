// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';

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
    Color shade(Color c) => t.onAccent.computeLuminance() > 0.5
        ? Color.lerp(c, Colors.black, 0.35)!
        : c;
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
    };
    return Semantics(
      button: true,
      label: label,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.5,
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(999),
            child: Ink(
              decoration: BoxDecoration(
                gradient: bg == null
                    ? (variant == KadakNeonButtonVariant.softGradient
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
