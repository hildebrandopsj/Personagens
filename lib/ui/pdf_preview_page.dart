import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../l10n/app_localizations.dart';
import '../providers/character_providers.dart';
import '../providers/characters_roster_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/rules_providers.dart';
import '../services/character_pdf_service.dart';

/// Interactive A4 PDF preview page with print, share, and save actions.
class PdfPreviewPage extends ConsumerStatefulWidget {
  final bool isBlank;

  const PdfPreviewPage({
    super.key,
    this.isBlank = false,
  });

  @override
  ConsumerState<PdfPreviewPage> createState() => _PdfPreviewPageState();
}

class _PdfPreviewPageState extends ConsumerState<PdfPreviewPage> {
  bool _didPersist = false;

  String _safeFileName(String name) {
    final sanitized = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return sanitized.isEmpty ? 'ficha_adnd.pdf' : 'ficha_$sanitized.pdf';
  }

  @override
  void initState() {
    super.initState();
    if (!widget.isBlank) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _persistIfNeeded();
      });
    }
  }

  Future<void> _persistIfNeeded() async {
    if (_didPersist || !mounted) return;
    _didPersist = true;

    try {
      await ref.read(charactersRosterProvider.notifier).persistActiveCharacter();
    } catch (_) {
      // Se falhar ao salvar, ainda permite visualizar o PDF em memória.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final character = ref.watch(characterProvider);
    final rules = ref.watch(rulesBundleProvider).value;
    final lang = ref.watch(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');

    final title = widget.isBlank
        ? (isEn ? 'Blank Character Sheet' : 'Ficha em Branco')
        : l10n.pdfPreviewTitle;

    final fileName = widget.isBlank
        ? (isEn ? 'blank_sheet_adnd_2e.pdf' : 'ficha_em_branco_adnd_2e.pdf')
        : _safeFileName(character.name);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: rules == null
          ? const Center(child: CircularProgressIndicator())
          : PdfPreview(
              initialPageFormat: PdfPageFormat.a4,
              canChangePageFormat: false,
              canChangeOrientation: false,
              pdfFileName: fileName,
              build: (_) => widget.isBlank
                  ? CharacterPdfService.generateBlankA4Sheet(
                      rules: rules,
                      languageCode: lang,
                    )
                  : CharacterPdfService.generateA4Sheet(
                      character: character,
                      rules: rules,
                      languageCode: lang,
                    ),
            ),
    );
  }
}