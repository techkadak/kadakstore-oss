// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';
import '../theme/ai_theme.dart';

class AiMarkdownBody extends StatelessWidget {
  final String content;
  final AiThemeTokens theme;
  final bool isUser;

  const AiMarkdownBody({
    super.key,
    required this.content,
    required this.theme,
    this.isUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isUser ? Colors.white : theme.textPrimary;
    final subColor = isUser ? Colors.white.withValues(alpha: 0.8) : theme.textSecondary;

    return MarkdownBody(
      data: content,
      selectable: true,
      extensionSet: md.ExtensionSet.gitHubFlavored,
      builders: {
        'pre': _CodeBlockBuilder(theme: theme),
      },
      onTapLink: (text, href, title) {
        if (href == null || href.isEmpty) return;
        final uri = Uri.tryParse(href);
        if (uri != null) {
          launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      styleSheet: MarkdownStyleSheet(
        p: TextStyle(color: textColor, fontSize: 14.5, height: 1.48),
        h1: TextStyle(color: textColor, fontSize: 19, fontWeight: FontWeight.w800),
        h2: TextStyle(color: textColor, fontSize: 17, fontWeight: FontWeight.w800),
        h3: TextStyle(color: textColor, fontSize: 15.5, fontWeight: FontWeight.w700),
        listBullet: TextStyle(color: isUser ? Colors.white : theme.accent, fontWeight: FontWeight.w700),
        a: TextStyle(
          color: isUser ? Colors.white : theme.accent,
          decoration: TextDecoration.underline,
          fontWeight: FontWeight.w600,
        ),
        blockquoteDecoration: BoxDecoration(
          color: (isUser ? Colors.white : theme.accent).withValues(alpha: 0.12),
          border: Border(left: BorderSide(color: isUser ? Colors.white : theme.accent, width: 3)),
          borderRadius: BorderRadius.circular(8),
        ),
        blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        code: TextStyle(
          fontFamily: 'monospace',
          fontSize: 12.5,
          color: isUser ? Colors.white : theme.accent,
          backgroundColor: (isUser ? Colors.black : theme.accent).withValues(alpha: 0.14),
        ),
        tableBorder: TableBorder.all(color: subColor.withValues(alpha: 0.25), width: 0.8),
        tableHead: TextStyle(color: textColor, fontWeight: FontWeight.w700, fontSize: 13),
        tableBody: TextStyle(color: textColor, fontSize: 13),
      ),
    );
  }
}

class _CodeBlockBuilder extends MarkdownElementBuilder {
  final AiThemeTokens theme;
  _CodeBlockBuilder({required this.theme});

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    var lang = 'code';
    var code = element.textContent;
    if (element.children != null && element.children!.isNotEmpty) {
      final first = element.children!.first;
      if (first is md.Element && first.tag == 'code') {
        final cls = first.attributes['class'] ?? '';
        if (cls.startsWith('language-')) {
          lang = cls.substring(9).trim();
        }
        code = first.textContent;
      }
    }
    final cleanCode = code.endsWith('\n') ? code.substring(0, code.length - 1) : code;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0D111C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.accent.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: Color(0xFF161D2E),
              borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
            ),
            child: Row(
              children: [
                Icon(Icons.code_rounded, size: 14, color: theme.accent),
                const SizedBox(width: 6),
                Text(
                  lang.toUpperCase(),
                  style: TextStyle(
                    color: theme.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: cleanCode));
                  },
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, size: 13, color: Color(0xFFA7B3CC)),
                      SizedBox(width: 4),
                      Text(
                        'Copy',
                        style: TextStyle(color: Color(0xFFA7B3CC), fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: SelectableText.rich(
              _highlightSyntax(cleanCode),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.5,
                height: 1.48,
                color: Color(0xFFE6EDF7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _highlightSyntax(String source) {
    const keywordPattern =
        r'\b(?:import|export|class|enum|struct|final|const|var|let|val|fun|def|void|async|await|return|if|else|for|while|switch|case|break|continue|try|catch|throw|new|true|false|null|nil|None|public|private|override|required|extends|implements|Future|Stream|Widget|String|int|double|bool)\b';
    final tokenRegex = RegExp(
      '(//.*|#.*|/\\*[\\s\\S]*?\\*/)|("(?:\\\\.|[^"\\\\])*"|\'(?:\\\\.|[^\'\\\\])*\')|($keywordPattern)|(\\b\\d+(?:\\.\\d+)?\\b)',
      multiLine: true,
    );

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final m in tokenRegex.allMatches(source)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: source.substring(cursor, m.start)));
      }
      Color color = const Color(0xFFE6EDF7);
      if (m.group(1) != null) {
        color = const Color(0xFF7D8AA8); // comments
      } else if (m.group(2) != null) {
        color = const Color(0xFFA5F396); // strings
      } else if (m.group(3) != null) {
        color = const Color(0xFFC792EA); // keywords
      } else if (m.group(4) != null) {
        color = const Color(0xFFF78C6C); // numbers
      }
      spans.add(TextSpan(text: m.group(0), style: TextStyle(color: color)));
      cursor = m.end;
    }
    if (cursor < source.length) {
      spans.add(TextSpan(text: source.substring(cursor)));
    }
    return TextSpan(children: spans);
  }
}
