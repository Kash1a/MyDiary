import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.storage, this.picker});

  final StorageService? storage;
  final ImagePicker? picker;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  UserProfile? _profile;
  bool _loaded = false;

  StorageService get _storage => widget.storage ?? StorageService();
  ImagePicker get _picker => widget.picker ?? ImagePicker();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = context.read<DatabaseService>();
    final p = await db.getProfile();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _name.text = p.name;
      _loaded = true;
    });
  }

  Future<void> _pick(bool avatar, ImageSource source) async {
    try {
      final path = await AppLockGuard.runSuppressed(() async {
        final file = await _picker.pickImage(
          source: source,
          requestFullMetadata: false,
        );
        if (file == null || _profile == null) return null;
        return _storage.saveImageBytes(
          await file.readAsBytes(),
          file.name.contains('.') ? '.${file.name.split('.').last}' : '.jpg',
        );
      });
      if (path == null || _profile == null) return;
      if (!mounted) return;
      setState(() {
        _profile = avatar
            ? _profile!.copyWith(avatar: path)
            : _profile!.copyWith(bannerBg: path);
      });
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.photoPickError)));
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _profile == null) return;
    final db = context.read<DatabaseService>();
    await db.saveProfile(_profile!.copyWith(name: name));
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = LiquidGlassTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: glass.canvasGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: LiquidGlassIconButton(
              icon: Icons.arrow_back,
              tooltip: l10n.closeLabel,
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          title: Text(
            l10n.profile,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        ),
        body: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Material(
                    color: glass.cardBackground,
                    borderRadius: BorderRadius.circular(glass.cardRadius),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          AvatarPicker(
                            relativePath: _profile?.avatar,
                            storage: _storage,
                            onGallery: () => _pick(true, ImageSource.gallery),
                            onCamera: () => _pick(true, ImageSource.camera),
                          ),
                          const SizedBox(height: 12),
                          BannerPicker(
                            relativePath: _profile?.bannerBg,
                            storage: _storage,
                            onGallery: () => _pick(false, ImageSource.gallery),
                            onCamera: () => _pick(false, ImageSource.camera),
                          ),
                          TextField(
                            key: const Key('profile_name'),
                            controller: _name,
                            style: TextStyle(
                              fontSize: AppTheme.inputFontSize(16),
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.nameLabel,
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _save,
                            child: Text(l10n.saveLabel),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
