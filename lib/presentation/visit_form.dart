import 'dart:developer';

import 'package:flutter/material.dart';

import 'style.dart';
import '../domain/visit.dart';

class VisitForm extends StatefulWidget {
  const VisitForm({required this.onSave, super.key});
  final Future<void> Function(VisitDraft) onSave;
  @override
  State<VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends State<VisitForm> {
  final shop = TextEditingController(), note = TextEditingController();
  Outcome? outcome;
  bool validate = false;
  bool saving = false;
  String? errorMessage;
  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() => validate = true);
    if (shop.text.trim().isEmpty || outcome == null || saving) return;
    setState(() {
      saving = true;
      errorMessage = null;
    });
    try {
      await widget.onSave(
        VisitDraft(shop: shop.text, outcome: outcome!, note: note.text),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error, stack) {
      log('Local save failed: ${error.runtimeType}', stackTrace: stack);
      if (mounted) {
        setState(() {
          errorMessage = error is SaveFailure
              ? 'Could not save on this phone. Check storage and retry.'
              : 'Unexpected error during save. Please try again.';
          saving = false;
        });
      }
    }
  }

  InputDecoration field(String hint, [String? error]) => InputDecoration(
    hintText: hint,
    errorText: error,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Color(0xffd5ded9)),
      borderRadius: BorderRadius.circular(14),
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        title: Text('Log visit', style: type(21)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Shop name', style: type(16)),
            const SizedBox(height: 9),
            TextField(
              controller: shop,
              enabled: !saving,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) {
                if (validate) setState(() {});
              },
              decoration: field(
                'Enter shop name',
                validate && shop.text.trim().isEmpty
                    ? 'Enter a shop name'
                    : null,
              ),
            ),
            const SizedBox(height: 24),
            Text('Outcome', style: type(16)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 9,
              children: [
                for (final option in Outcome.values)
                  ChoiceChip(
                    label: Text(option.label),
                    selected: outcome == option,
                    selectedColor: mint,
                    backgroundColor: Colors.white,
                    onSelected: saving
                        ? null
                        : (_) => setState(() => outcome = option),
                  ),
              ],
            ),
            if (validate && outcome == null)
              Text(
                'Choose an outcome',
                style: type(13, Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 24),
            Text('Note (optional)', style: type(16)),
            const SizedBox(height: 9),
            TextField(
              controller: note,
              enabled: !saving,
              textCapitalization: TextCapitalization.sentences,
              minLines: 4,
              maxLines: 8,
              decoration: field('Anything to remember?'),
            ),
            const SizedBox(height: 26),
            if (errorMessage case final message?)
              Text(message, style: const TextStyle(color: Colors.red)),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Saving…' : 'Save visit'),
            ),
            gap,
            Text(
              'You can save even when offline',
              style: type(13, muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
