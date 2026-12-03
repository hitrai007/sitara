import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../services/local_store.dart';
import '../../widgets/common.dart';

/// "Ask Sitara", a coming-soon door with a real first step (Hitesh, 3 Dec 2026): the reader types a
/// question, then hears what is coming. No price (D3). Questions stay on the phone (D12).
/// Placeholder copy until the final hook lands.
class AskSitaraTile extends StatefulWidget {
  const AskSitaraTile({super.key});

  @override
  State<AskSitaraTile> createState() => _AskSitaraTileState();
}

class _AskSitaraTileState extends State<AskSitaraTile> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final q = _c.text.trim();
    if (q.isEmpty) return;
    HapticFeedback.lightImpact();
    LocalStore.instance.addAskQuestion(q);
    _c.clear();
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: SitaraColors.paper,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ASK SITARA', style: SitaraType.label(11, color: SitaraColors.dusk)),
            const SizedBox(height: 10),
            Text('Almost here.', style: SitaraType.display(28)),
            const SizedBox(height: 12),
            Text(
              'Soon you can ask about your day, the people close to you, and how your home feels. '
              'Plain answers, no jargon. We kept your question, so it is the first one answered.',
              style: SitaraType.body(15.5, color: SitaraColors.inkSoft, height: 1.5),
            ),
            const SizedBox(height: 24),
            SitaraButton(label: 'Okay', onPressed: () => Navigator.of(ctx).pop()),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: SitaraColors.ink.withValues(alpha: 0.04),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Ask Sitara', style: SitaraType.body(15.5, color: SitaraColors.ink, weight: FontWeight.w600)),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _c,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              onChanged: (_) => setState(() {}),
              style: SitaraType.body(15, color: SitaraColors.ink),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'What would you like to ask?',
                hintStyle: SitaraType.body(14.5, color: SitaraColors.muted),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Ask',
            onPressed: _c.text.trim().isEmpty ? null : _send,
            icon: Icon(Icons.arrow_upward_rounded,
                size: 20, color: _c.text.trim().isEmpty ? SitaraColors.paperDeep : SitaraColors.dusk),
          ),
        ]),
      ]),
    );
  }
}
