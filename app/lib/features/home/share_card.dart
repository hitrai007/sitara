import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/share_sheet.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'home_widgets.dart';

/// Today's headline as a 9:16 card for WhatsApp Status and Stories (v0.7.0). Cream paper, one big
/// serif line, the time in lavender, a small Sitara mark. Only ever your own day: no scores, never a
/// verdict on a named person.
Future<void> showShareCard(BuildContext context, String headline) {
  return showDialog<void>(
    context: context,
    barrierColor: SitaraColors.ink.withValues(alpha: 0.55),
    builder: (_) => _ShareDialog(headline: headline),
  );
}

class _ShareDialog extends StatefulWidget {
  const _ShareDialog({required this.headline});
  final String headline;

  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final box = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await box.toImage(pixelRatio: 1080 / box.size.width);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      await Share.shareXFiles([XFile.fromData(bytes, mimeType: 'image/png', name: 'sitara-today.png')],
          sharePositionOrigin: mounted ? shareOrigin(context) : null);
    } catch (e) {
      if (mounted) shareFailed(context, e, 'today card');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width * 0.72;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(
          key: _key,
          child: Container(
            width: w,
            height: w * 16 / 9,
            decoration: BoxDecoration(color: SitaraColors.paper, borderRadius: BorderRadius.circular(18)),
            padding: EdgeInsets.fromLTRB(w * 0.1, w * 0.16, w * 0.1, w * 0.1),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('TODAY', style: SitaraType.label(w * 0.035)),
              SizedBox(height: w * 0.05),
              Text.rich(TextSpan(children: timeSpans(widget.headline, SitaraType.display(w * 0.1)))),
              const Spacer(),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Image.asset('assets/brand/wordmark.png', height: w * 0.08),
                const Spacer(),
                Text('sitara.today', style: SitaraType.body(w * 0.038, color: SitaraColors.muted)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: w,
          child: SitaraButton(label: _busy ? 'Getting it ready' : 'Share', dark: true, onPressed: _busy ? null : _share),
        ),
      ]),
    );
  }
}
