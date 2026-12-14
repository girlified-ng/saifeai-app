import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:girlified/components/snackbars/custom_snackbar.dart';
import 'package:girlified/core/constants/colors.dart';
import 'package:girlified/core/utilities/protection_app_store.dart';
import 'package:girlified/core/utilities/protection_keyword_store.dart';
import 'package:girlified/data/services/digital_safeguard_service.dart';
import 'package:girlified/presentation/widgets/protected_apps_selector.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';

class SocialProtectionSetupScreen extends StatefulWidget {
  const SocialProtectionSetupScreen({super.key});

  @override
  State<SocialProtectionSetupScreen> createState() =>
      _SocialProtectionSetupScreenState();
}

class _SocialProtectionSetupScreenState
    extends State<SocialProtectionSetupScreen> {
  final TextEditingController keywordController = TextEditingController();
  List<String> keywords =
      List<String>.from(ProtectionKeywordStore.defaultKeywords);
  List<String> enabledAppIds =
      List<String>.from(ProtectionAppStore.defaultEnabledAppIds);
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSavedSettings();
  }

  @override
  void dispose() {
    keywordController.dispose();
    super.dispose();
  }

  void _loadSavedSettings() {
    final List<String> savedKeywords = ProtectionKeywordStore.readKeywords();
    final List<String> savedApps = ProtectionAppStore.readEnabledAppIds();

    setState(() {
      if (savedKeywords.isNotEmpty) {
        keywords = savedKeywords;
      }
      enabledAppIds = savedApps;
    });
  }

  Future<void> _addKeyword(String keyword) async {
    final String normalized = keyword.trim().toLowerCase();
    if (normalized.isEmpty || keywords.contains(normalized)) return;

    setState(() {
      keywords.add(normalized);
      keywordController.clear();
    });
  }

  void _removeKeyword(String keyword) {
    setState(() => keywords.remove(keyword));
  }

  Future<void> _saveSettings() async {
    if (keywords.isEmpty) {
      customErrorMessageSnackbar(
        title: 'Message',
        message: 'Please provide at least one keyword to monitor',
      );
      return;
    }

    if (enabledAppIds.isEmpty) {
      customErrorMessageSnackbar(
        title: 'Message',
        message: 'Select at least one app to protect',
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      await ProtectionKeywordStore.saveAndSync(keywords);
      await ProtectionAppStore.saveAndSync(enabledAppIds);

      if (!mounted) return;

      customSuccessMessageSnackbar(
        title: 'Saved',
        message: 'Your protection settings have been updated',
      );

      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Get.back();
      }
    } catch (error) {
      if (!mounted) return;
      customErrorMessageSnackbar(
        title: 'Error',
        message: 'Could not save settings. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkThemeBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: isSaving ? null : () => Get.back(),
        ),
        title: const Text(
          'Protection Settings',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontFamily: 'SF Pro',
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildKeywordsSection(),
                    const SizedBox(height: 40),
                    _buildProtectedAppsSection(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: isSaving ? null : _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.electricLilac,
                    foregroundColor: AppColors.whiteColor,
                    disabledBackgroundColor:
                        AppColors.electricLilac.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 8,
                    shadowColor: AppColors.electricLilac.withOpacity(0.5),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save Settings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'SF Pro',
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeywordsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Harassment Filter',
          style: TextStyle(
            color: AppColors.whiteColor,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontFamily: 'SF Pro',
            height: 1.2,
          ),
        ).animate().fadeIn().slideY(begin: 0.2, end: 0),
        const SizedBox(height: 12),
        Text(
          'Add words or phrases you want SaifeAI to instantly block from your view.',
          style: TextStyle(
            color: AppColors.whiteColor.withOpacity(0.7),
            fontSize: 15,
            fontFamily: 'SF Pro',
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _buildKeywordInput()),
            const SizedBox(width: 12),
            IconButton(
              icon: const Icon(
                FluentIcons.add_circle_24_filled,
                color: AppColors.electricLilac,
                size: 32,
              ),
              onPressed: isSaving ? null : () => _addKeyword(keywordController.text),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: keywords
              .map(
                (kw) => Chip(
                  label: Text(kw, style: const TextStyle(color: Colors.black)),
                  backgroundColor: AppColors.electricLilac.withOpacity(0.2),
                  deleteIcon:
                      const Icon(Icons.close, size: 16, color: Colors.white70),
                  onDeleted: isSaving ? null : () => _removeKeyword(kw),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: AppColors.electricLilac.withOpacity(0.5),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildProtectedAppsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Protected Apps',
          style: TextStyle(
            color: AppColors.whiteColor,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontFamily: 'SF Pro',
            height: 1.2,
          ),
        ).animate().fadeIn().slideY(begin: 0.2, end: 0),
        const SizedBox(height: 12),
        Text(
          Platform.isIOS
              ? 'Choose which apps to protect. On iOS you must also select apps in the system picker so SaifeAI can shield them.'
              : 'Choose which apps SaifeAI should monitor for harmful content.',
          style: TextStyle(
            color: AppColors.whiteColor.withOpacity(0.7),
            fontSize: 15,
            fontFamily: 'SF Pro',
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 16),
        ProtectedAppsSelector(
          enabledAppIds: enabledAppIds,
          enabled: !isSaving,
          onChanged: (updated) => setState(() => enabledAppIds = updated),
        ),
        if (Platform.isIOS) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isSaving
                  ? null
                  : () async {
                      await DigitalSafeguardService().presentAppPicker();
                    },
              icon: const Icon(FluentIcons.apps_24_regular, color: AppColors.electricLilac),
              label: const Text(
                'Select Apps in iOS Picker',
                style: TextStyle(color: AppColors.electricLilac),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.electricLilac.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildKeywordInput() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: keywordController,
        enabled: !isSaving,
        style: const TextStyle(color: AppColors.whiteColor),
        textInputAction: TextInputAction.done,
        onSubmitted: _addKeyword,
        decoration: InputDecoration(
          border: InputBorder.none,
          icon: const Icon(FluentIcons.add_24_regular, color: AppColors.grayColor),
          hintText: 'Add keyword...',
          hintStyle: TextStyle(color: AppColors.grayColor.withOpacity(0.8)),
        ),
      ),
    );
  }
}
