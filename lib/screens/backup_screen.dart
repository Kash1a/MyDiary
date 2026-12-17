import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../services/legacy_importer.dart';
import '../services/web_file_service.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, this.service});

  final BackupService? service;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _password = TextEditingController();
  String _status = '';

  BackupService _svc() =>
      widget.service ?? BackupService(db: context.read<DatabaseService>());

  Future<void> _export() async {
    final svc = _svc();
    final entries = await context.read<DatabaseService>().getAllDiaryEntries();
    if (_password.text.isEmpty && mounted) {
      final hasLocation = svc.containsSensitiveLocation(entries);
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppLocalizations.of(ctx).warningLabel),
          content: Text(
            '${AppLocalizations.of(ctx).unencryptedBackupWarning}'
            '${hasLocation ? AppLocalizations.of(ctx).sensitiveLocationWarning : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppLocalizations.of(ctx).cancelLabel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppLocalizations.of(ctx).continueLabel),
            ),
          ],
        ),
      );
      if (go != true) return;
    }
    final password = _password.text.isEmpty ? null : _password.text;
    if (kIsWeb) {
      final bytes = await svc.exportBytes(password: password);
      await WebFileService().saveExportFile(bytes, 'MyDiaryBackup.zip');
      if (!mounted) return;
      setState(() => _status = 'Đã xuất');
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android) {
      final bytes = await svc.exportBytes(password: password);
      final saved = await FilePicker.saveFile(
        fileName: 'MyDiaryBackup_${DateTime.now().millisecondsSinceEpoch}.zip',
        bytes: bytes,
        mimeType: 'application/zip',
      );
      if (!mounted || saved == null) return;
      setState(() => _status = 'Đã xuất');
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = await svc.exportZip(password: password, outputDir: dir);
    if (!mounted) return;
    setState(() => _status = 'Đã xuất: ${file.path}');
  }

  Future<void> _import() async {
    final password = _password.text.isEmpty ? null : _password.text;
    if (kIsWeb) {
      final picked = await WebFileService().pickImportFile();
      if (picked == null) return;
      final result = await _svc().importBytes(picked.bytes, password: password);
      if (!mounted) return;
      setState(
        () => _status = result.ok
            ? 'Nhật ký ${result.diaries}, memo ${result.memos}, contacts ${result.contacts}'
            : result.warnings.join(', '),
      );
      return;
    }
    final picked = await FilePicker.pickFile();
    if (picked == null || picked.path == null) return;
    final result = await _svc().importZip(
      File(picked.path!),
      password: password,
    );
    if (!mounted) return;
    setState(
      () => _status = result.ok
          ? 'Nhật ký ${result.diaries}, memo ${result.memos}, contacts ${result.contacts}'
          : result.warnings.join(', '),
    );
  }

  Future<void> _importLegacy() async {
    final picked = await FilePicker.pickFile();
    if (picked == null || picked.path == null) return;
    if (!mounted) return;
    final result = await LegacyImporter(db: context.read<DatabaseService>())
        .importZip(File(picked.path!));
    if (!mounted) return;
    setState(
      () => _status = result.ok
          ? 'Legacy: nhật ký ${result.diaries}, memo ${result.memos}${result.warnings.isEmpty ? '' : '; ${result.warnings.join(', ')}'}'
          : result.warnings.join(', '),
    );
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context).backup,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              key: const Key('backup_password'),
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu (tùy chọn)',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _export,
              child: Text(AppLocalizations.of(context).exportLabel),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _import,
              child: Text(AppLocalizations.of(context).importLabel),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _importLegacy,
              child: Text(AppLocalizations.of(context).importOriginal),
            ),
            const SizedBox(height: 16),
            Text(_status, key: const Key('backup_status')),
          ],
        ),
      ),
    );
  }
}
