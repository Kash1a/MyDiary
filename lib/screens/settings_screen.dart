import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../widgets/passkey_settings_tile.dart';
import '../widgets/appearance_settings.dart';
import '../widgets/custom_theme_picker.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/web_app_frame.dart';
import '../services/context_service.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import 'backup_screen.dart';
import 'profile_screen.dart';
import 'set_pin_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _persistProfile(BuildContext context) async {
    try {
      final db = context.read<DatabaseService>();
      final theme = context.read<AppTheme>();
      final p = await db.getProfile();
      await db.saveProfile(
        p.copyWith(themeId: theme.currentThemeId, language: theme.language),
      );
    } catch (_) {}
  }

  Future<void> _openPinMenu(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<PinMenuChoice>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('pin_action_create'),
              leading: const Icon(Icons.lock_outline),
              title: Text(l10n.createPin),
              onTap: () => Navigator.pop(ctx, PinMenuChoice.create),
            ),
            ListTile(
              key: const Key('pin_action_change'),
              leading: const Icon(Icons.lock_reset),
              title: Text(l10n.changePin),
              onTap: () => Navigator.pop(ctx, PinMenuChoice.change),
            ),
            ListTile(
              key: const Key('pin_action_remove'),
              leading: const Icon(Icons.lock_open),
              title: Text(l10n.removePin),
              onTap: () => Navigator.pop(ctx, PinMenuChoice.remove),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    final auth = context.read<AuthService?>();
    final hasPin = auth != null && await auth.isPinSet();
    if (!context.mounted) return;
    switch (resolvePinMenu(hasPin, choice)) {
      case PinMenuResult.noPin:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.pinNotSet)));
      case PinMenuResult.alreadySet:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.pinAlreadySet)));
      case PinMenuResult.create:
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const SetPinScreen(mode: PinSetupMode.create),
          ),
        );
      case PinMenuResult.change:
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const SetPinScreen(mode: PinSetupMode.change),
          ),
        );
      case PinMenuResult.remove:
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const SetPinScreen(mode: PinSetupMode.remove),
          ),
        );
    }
  }

  void _openSheet(BuildContext context, Widget child) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: WebAppFrame.maxWidth),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, List<Widget> children) {
    final glass = LiquidGlassTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Material(
        color: glass.cardBackground,
        borderRadius: BorderRadius.circular(glass.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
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
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: LiquidGlassIconButton(
              icon: Icons.arrow_back,
              tooltip: l10n.closeLabel,
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          title: Text(
            l10n.settings,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        ),
        body: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 16, 4),
              child: Text(
                l10n.appearance,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _card(context, [
              RadioGroup<String>(
                groupValue: theme.currentThemeId,
                onChanged: (v) {
                  if (v != null) {
                    theme.setThemeId(v);
                    _persistProfile(context);
                    if (v == 'custom') {
                      _openSheet(context, const CustomThemePicker());
                    }
                  }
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
                    Listener(
                      onPointerDown: (_) {
                        if (theme.currentThemeId == 'custom') {
                          _openSheet(
                            context,
                            const CustomThemePicker(),
                          );
                        }
                      },
                      child: RadioListTile<String>(
                        title: Text(l10n.themeCustom),
                        value: 'custom',
                        secondary: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 8,
                              backgroundColor: theme.customSeed,
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                title: Text(l10n.background),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openSheet(context, const AppearanceSettings()),
              ),
              SwitchListTile(
                title: Text(l10n.darkMode),
                value: theme.mode == ThemeMode.dark,
                onChanged: (_) => theme.toggleTheme(),
              ),
              ListTile(
                title: Text(l10n.language),
                subtitle: Text(switch (theme.language) {
                  'vi' => l10n.langVi,
                  'ja' => l10n.langJa,
                  _ => l10n.langEn,
                }),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openSheet(
                  context,
                  Column(
                    children: [
                      for (final language in [
                        ('vi', l10n.langVi),
                        ('en', l10n.langEn),
                        ('ja', l10n.langJa),
                      ])
                        ListTile(
                          title: Text(language.$2),
                          trailing: theme.language == language.$1
                              ? const Icon(Icons.check)
                              : null,
                          onTap: () {
                            theme.setLanguage(language.$1);
                            _persistProfile(context);
                            Navigator.pop(context);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              SwitchListTile(
                key: const Key('reduce_motion'),
                title: Text(l10n.reduceMotion),
                subtitle: Text(l10n.reduceMotionSub),
                value: theme.reduceMotion,
                onChanged: theme.setReduceMotion,
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 4),
              child: Text(
                l10n.diarySection,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _card(context, [
              Builder(
                builder: (context) {
                  ContextService? ctx;
                  try {
                    ctx = context.read<ContextService>();
                  } catch (_) {}
                  if (ctx == null) return const SizedBox.shrink();
                  return Column(
                    children: [
                      SwitchListTile(
                        title: Text(l10n.weatherAuto),
                        subtitle: Text(l10n.weatherAutoSub),
                        value: ctx.weatherAutoEnabled,
                        onChanged: (v) async {
                          await ctx!.setWeatherAutoEnabled(v);
                          (context as Element).markNeedsBuild();
                        },
                      ),
                      SwitchListTile(
                        title: Text(l10n.locationDetailed),
                        value: ctx.locationDetailedEnabled,
                        onChanged: (v) async {
                          await ctx!.setLocationDetailedEnabled(v);
                          (context as Element).markNeedsBuild();
                        },
                      ),
                    ],
                  );
                },
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 4),
              child: Text(
                l10n.securityAndData,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _card(context, [
              ListTile(
                key: const Key('pin_settings'),
                leading: const Icon(Icons.lock_outline),
                title: Text(l10n.pin),
                onTap: () => _openPinMenu(context),
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(l10n.profile),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  );
                },
              ),
              Builder(
                builder: (context) {
                  final auth = context.read<AuthService?>();
                  if (auth == null || !auth.supportsPasskey) {
                    return const SizedBox.shrink();
                  }
                  return PasskeySettingsTile(auth: auth);
                },
              ),
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: Text(l10n.backup),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BackupScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(l10n.about),
                subtitle: Text(l10n.aboutSub),
              ),
            ]),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
