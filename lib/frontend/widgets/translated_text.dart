import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../backend/services/translation_service.dart';

class TranslatedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const TranslatedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<TranslationService>(
      builder: (context, ts, _) {
        return FutureBuilder<String>(
          key: ValueKey('${text}_${ts.currentCode}'), // forces rebuild on language change
          future: ts.translate(text),
          builder: (context, snap) {
            return Text(
              snap.data ?? text,
              style: style,
              textAlign: textAlign,
              maxLines: maxLines,
              overflow: overflow,
            );
          },
        );
      },
    );
  }
}
