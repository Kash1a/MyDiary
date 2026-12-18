import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';
import '../services/context_service.dart';
import '../theme/app_theme.dart';

class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    required this.initial,
    required this.detailedEnabled,
    this.contextService,
  });

  final Location initial;
  final bool detailedEnabled;
  final ContextService? contextService;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  late final TextEditingController _name;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial.name);
    _address = TextEditingController(text: widget.initial.address ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _useCurrent() async {
    final svc = widget.contextService;
    if (svc == null) return;
    try {
      final result = await svc.fetchCurrentLocation(
        detailedAddress: widget.detailedEnabled,
      );
      if (!mounted) return;
      final loc = result.location;
      if (loc == null) {
        final l10n = AppLocalizations.of(context);
        final msg = switch (result.status) {
          LocationFetchStatus.denied ||
          LocationFetchStatus.deniedForever => l10n.gpsPermissionDenied,
          LocationFetchStatus.serviceDisabled => l10n.gpsDisabled,
          LocationFetchStatus.timeout => l10n.gpsTimeout,
          _ => l10n.gpsUnavailable,
        };
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        return;
      }
      setState(() {
        _name.text = loc.name;
        _address.text = loc.address ?? '';
      });
      Navigator.pop(
        context,
        Location(
          name: loc.name,
          address: widget.detailedEnabled ? loc.address : null,
          latitude: loc.latitude,
          longitude: loc.longitude,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).gpsUnavailable)),
      );
    }
  }

  void _save() {
    Navigator.pop(
      context,
      Location(
        name: _name.text.trim(),
        address: widget.detailedEnabled && _address.text.trim().isNotEmpty
            ? _address.text.trim()
            : null,
        latitude:
            _name.text.trim() == widget.initial.name.trim() &&
                _address.text.trim() == (widget.initial.address ?? '').trim()
            ? widget.initial.latitude
            : null,
        longitude:
            _name.text.trim() == widget.initial.name.trim() &&
                _address.text.trim() == (widget.initial.address ?? '').trim()
            ? widget.initial.longitude
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        AppLocalizations.of(context).locationLabel,
        style: const TextStyle(fontFamily: AppTheme.fontFamily),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('location_name_field'),
            controller: _name,
            style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).locationLabel,
            ),
          ),
          if (widget.detailedEnabled)
            TextField(
              key: const Key('location_address_field'),
              controller: _address,
              style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).locationDetailed,
              ),
            ),
          if (widget.contextService != null)
            TextButton(
              key: const Key('use_current_location'),
              onPressed: _useCurrent,
              child: Text(AppLocalizations.of(context).useCurrentLocation),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocalizations.of(context).cancelLabel),
        ),
        TextButton(
          onPressed: _save,
          child: Text(AppLocalizations.of(context).saveLabel),
        ),
      ],
    );
  }
}
