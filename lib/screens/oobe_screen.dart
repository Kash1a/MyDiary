import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/user_profile.dart';
import '../services/app_lock_guard.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/banner_picker.dart';
import '../widgets/liquid_glass.dart';
import 'topic_diary_screen.dart';

class OobeScreen extends StatefulWidget {
  const OobeScreen({super.key, this.storage, this.picker});

  final StorageService? storage;
  final ImagePicker? picker;

  @override
  State<OobeScreen> createState() => _OobeScreenState();
}

class _OobeScreenState extends State<OobeScreen> {
  int _step = 0;
  String _themeId = 'taki_sky';
  final _name = TextEditingController();
  String? _avatar;
  String? _banner;

  StorageService get _storage => widget.storage ?? StorageService();
  ImagePicker get _picker => widget.picker ?? ImagePicker();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick(bool avatar, ImageSource source) async {
    try {
      final path = await AppLockGuard.runSuppressed(() async {
        final file = await _picker.pickImage(
          source: source,
          requestFullMetadata: false,
        );
        if (file == null) return null;
        return _storage.saveImageBytes(
          await file.readAsBytes(),
          file.name.contains('.') ? '.${file.name.split('.').last}' : '.jpg',
        );
      });
      if (path == null) return;
      if (!mounted) return;
      setState(() {
        if (avatar) {
          _avatar = path;
        } else {
          _banner = path;
        }
      });
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.photoPickError)));
    }
  }

  Future<void> _finish() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final theme = context.read<AppTheme>();
    theme.setThemeId(_themeId);
    final db = context.read<DatabaseService>();
    final existing = await db.getProfile();
    await db.saveProfile(
      UserProfile(
        name: name,
        avatar: _avatar,
        bannerBg: _banner,
        themeId: _themeId,
        language: existing.language,
      ),
    );
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('oobe_complete', true);
    await sp.setString('theme_id', _themeId);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DiaryHomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: glass.canvasGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: _step == 0
              ? null
              : Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: LiquidGlassIconButton(
                    icon: Icons.arrow_back,
                    tooltip: l10n.closeLabel,
                    onPressed: () => setState(() => _step = 0),
                  ),
                ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _step == 0 ? _themeStep() : _profileStep(),
          ),
        ),
      ),
    );
  }

  Widget _themeStep() {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        const Spacer(),
        Text(
          l10n.welcome,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 24,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.welcomeSubtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 32),
        Material(
          color: LiquidGlassTheme.of(context).cardBackground,
          borderRadius: BorderRadius.circular(
            LiquidGlassTheme.of(context).cardRadius,
          ),
          child: RadioGroup<String>(
            groupValue: _themeId,
            onChanged: (v) {
              if (v != null) setState(() => _themeId = v);
            },
            child: Column(
              children: [
                RadioListTile<String>(
                  title: Text(l10n.themeTaki),
                  value: 'taki_sky',
                ),
                RadioListTile<String>(
                  title: Text(l10n.themeMitsuha),
                  value: 'mitsuha_coral',
                ),
                RadioListTile<String>(
                  title: Text(l10n.themeCustom),
                  value: 'custom',
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => setState(() => _step = 1),
            child: Text(l10n.continueLabel),
          ),
        ),
      ],
    );
  }

  Widget _profileStep() {
    final l10n = AppLocalizations.of(context);
    final canFinish = _name.text.trim().isNotEmpty;
    return Column(
      children: [
        Text(
          l10n.profile,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 22,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        AvatarPicker(
          relativePath: _avatar,
          storage: _storage,
          onGallery: () => _pick(true, ImageSource.gallery),
          onCamera: () => _pick(true, ImageSource.camera),
        ),
        BannerPicker(
          relativePath: _banner,
          storage: _storage,
          onGallery: () => _pick(false, ImageSource.gallery),
          onCamera: () => _pick(false, ImageSource.camera),
        ),
        TextField(
          key: const Key('oobe_name'),
          controller: _name,
          onChanged: (_) => setState(() {}),
          style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
          decoration: InputDecoration(labelText: l10n.nameLabel),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: canFinish ? _finish : null,
            child: Text(l10n.doneLabel),
          ),
        ),
      ],
    );
  }
}
