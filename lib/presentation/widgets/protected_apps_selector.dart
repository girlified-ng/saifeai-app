import 'package:flutter/material.dart';
import 'package:girlified/components/snackbars/custom_snackbar.dart';
import 'package:girlified/core/constants/colors.dart';
import 'package:girlified/core/utilities/protection_app_store.dart';

class ProtectedAppsSelector extends StatefulWidget {
  const ProtectedAppsSelector({
    super.key,
    required this.enabledAppIds,
    required this.onChanged,
    this.autoSave = false,
    this.enabled = true,
    this.lightTheme = false,
  });

  final List<String> enabledAppIds;
  final ValueChanged<List<String>> onChanged;
  final bool autoSave;
  final bool enabled;
  final bool lightTheme;

  @override
  State<ProtectedAppsSelector> createState() => _ProtectedAppsSelectorState();
}

class _ProtectedAppsSelectorState extends State<ProtectedAppsSelector> {
  late List<String> _enabledAppIds;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _enabledAppIds = List<String>.from(widget.enabledAppIds);
  }

  @override
  void didUpdateWidget(ProtectedAppsSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabledAppIds != widget.enabledAppIds) {
      _enabledAppIds = List<String>.from(widget.enabledAppIds);
    }
  }

  Future<void> _toggleApp(String appId, bool enabled) async {
    if (!widget.enabled || _isSaving) return;

    final List<String> updated = List<String>.from(_enabledAppIds);
    if (enabled) {
      if (!updated.contains(appId)) updated.add(appId);
    } else {
      updated.remove(appId);
    }

    if (updated.isEmpty) return;

    setState(() {
      _enabledAppIds = updated;
      _isSaving = widget.autoSave;
    });

    widget.onChanged(updated);

    if (!widget.autoSave) return;

    try {
      await ProtectionAppStore.saveAndSync(updated);
      if (mounted && widget.autoSave) {
        customSuccessMessageSnackbar(
          title: 'Updated',
          message: 'Protected apps saved',
        );
      }
    } catch (_) {
      if (mounted && widget.autoSave) {
        customErrorMessageSnackbar(
          title: 'Error',
          message: 'Could not update protected apps',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color cardColor =
        widget.lightTheme ? Colors.white : AppColors.cardBackground;
    final Color titleColor =
        widget.lightTheme ? const Color(0xFF1A1A2E) : Colors.white;
    final Color subtitleColor = widget.lightTheme
        ? const Color(0xFF6B7280)
        : Colors.white.withOpacity(0.5);

    return Column(
      children: ProtectionAppStore.availableApps.map((app) {
        final bool isEnabled = _enabledAppIds.contains(app.id);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isEnabled
                  ? AppColors.electricLilac.withOpacity(0.6)
                  : (widget.lightTheme
                      ? const Color(0xFFE5E7EB)
                      : Colors.white.withOpacity(0.08)),
            ),
          ),
          child: SwitchListTile(
            value: isEnabled,
            onChanged: (!widget.enabled || _isSaving)
                ? null
                : (value) => _toggleApp(app.id, value),
            activeColor: AppColors.electricLilac,
            title: Row(
              children: [
                Text(app.icon, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Text(
                  app.label,
                  style: TextStyle(
                    color: titleColor,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'SF Pro',
                  ),
                ),
              ],
            ),
            // subtitle: Text(
            //   isEnabled ? 'Protection enabled' : 'Protection disabled',
            //   style: TextStyle(
            //     color: isEnabled ? AppColors.tealColor : subtitleColor,
            //     fontSize: 13,
            //   ),
            // ),
          ),
        );
      }).toList(),
    );
  }
}
