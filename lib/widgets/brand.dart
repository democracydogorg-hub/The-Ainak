import 'package:flutter/material.dart';

import '../theme.dart';

/// The Ainak branding: the gold/green eye logo the shops already use.
/// Files: assets/logo_wide.jpg (full wordmark) and assets/logo_mark.png (icon).
class AinakLogo extends StatelessWidget {
  const AinakLogo({super.key, this.height = 54, this.wordmark = true, this.tagline = true});
  final double height;
  final bool wordmark;
  final bool tagline;

  @override
  Widget build(BuildContext context) {
    return wordmark ? _wide() : _mark();
  }

  Widget _wide() {
    // the jpg has a white backdrop; rounding it keeps the brand plate looking
    // deliberate on the dark canvas
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Image.asset('assets/logo_wide.jpg', height: height, fit: BoxFit.contain),
      ),
    );
  }

  Widget _mark() => ClipRRect(
        borderRadius: BorderRadius.circular(height * 0.26),
        child: Container(
          color: Colors.white,
          padding: EdgeInsets.all(height * 0.06),
          child: Image.asset('assets/logo_mark.png', height: height, width: height, fit: BoxFit.contain),
        ),
      );
}

/// Small logo + name used in app bars and PDF headers.
class AinakBrandRow extends StatelessWidget {
  const AinakBrandRow({super.key, this.size = 26, this.subtitle});
  final double size;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      AinakLogo(height: size, wordmark: false),
      const SizedBox(width: 8),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('The Ainak',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
          if (subtitle != null)
            Text(subtitle!,
                style: const TextStyle(fontSize: 10.5, color: AinakColors.muted, fontWeight: FontWeight.w400)),
        ],
      ),
    ]);
  }
}
