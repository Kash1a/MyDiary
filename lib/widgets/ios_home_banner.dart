import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../platform/browser_chrome.dart';
import '../theme/app_theme.dart';

const iosHomeBannerDismissedKey = 'ios_home_banner_dismissed';

class IosHomeBanner extends StatefulWidget {
  const IosHomeBanner({
    super.key,
    this.forceVisible = false,
    this.prefs,
  });

  final bool forceVisible;
  final SharedPreferences? prefs;

  @override
  State<IosHomeBanner> createState() => _IosHomeBannerState();
}

class _IosHomeBannerState extends State<IosHomeBanner> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.forceVisible) {
      setState(() => _visible = true);
      return;
    }
    if (!isIosSafari() || isStandaloneDisplay()) return;
    final sp = widget.prefs ?? await SharedPreferences.getInstance();
    if (!mounted) return;
    if (sp.getBool(iosHomeBannerDismissedKey) == true) return;
    setState(() => _visible = true);
  }

  Future<void> _dismiss() async {
    final sp = widget.prefs ?? await SharedPreferences.getInstance();
    await sp.setBool(iosHomeBannerDismissedKey, true);
    if (mounted) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Material(
      color: AppTheme.takiSkyAccent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.iosAddToHomeHint,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: Colors.white,
                ),
              ),
            ),
            IconButton(
              key: const Key('ios_home_banner_close'),
              onPressed: _dismiss,
              icon: const Icon(Icons.close, color: Colors.white),
              tooltip: l10n.closeLabel,
            ),
          ],
        ),
      ),
    );
  }
}
