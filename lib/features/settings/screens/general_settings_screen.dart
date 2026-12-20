import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../app/providers/theme_provider.dart';
import '../../../core/services/local_storage_service.dart';

/// General Settings Screen - Language, Theme, Currency
class GeneralSettingsScreen extends ConsumerStatefulWidget {
  const GeneralSettingsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<GeneralSettingsScreen> createState() => _GeneralSettingsScreenState();
}

class _GeneralSettingsScreenState extends ConsumerState<GeneralSettingsScreen> {
  late String _selectedLanguage;
  late String _selectedCurrency;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final storage = LocalStorageService();
    final language = await storage.getLanguage();
    final currency = await storage.getCurrency();
    
    setState(() {
      _selectedLanguage = language == 'en' ? 'English' : language;
      _selectedCurrency = currency;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final selectedTheme = switch (themeMode) {
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'System',
      _ => 'Light',
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('General Settings'),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Language Setting
              _buildSectionTitle(context, 'Language'),
              const SizedBox(height: 12),
              _buildSettingCard(
                context,
                'Language',
                _selectedLanguage,
                Icons.language,
                () => _showLanguageDialog(),
              ),
              const SizedBox(height: 24),

              // Theme Setting
              _buildSectionTitle(context, 'Theme'),
              const SizedBox(height: 12),
              _buildSettingCard(
                context,
                'Display Theme',
                selectedTheme,
                Icons.brightness_6,
                () => _showThemeDialog(),
              ),
              const SizedBox(height: 24),

              // Currency Setting
              _buildSectionTitle(context, 'Currency'),
              const SizedBox(height: 12),
              _buildSettingCard(
                context,
                'Currency',
                _selectedCurrency,
                Icons.currency_exchange,
                () => _showCurrencyDialog(),
              ),
              const SizedBox(height: 24),

              // Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.info.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppColors.info,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Settings are saved automatically. Changes will take effect immediately.',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppColors.info,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
    );
  }

  Widget _buildSettingCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.gray200,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ],
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['English', 'Spanish', 'French', 'Portuguese']
              .map((lang) => RadioListTile<String>(
                    title: Text(lang),
                    value: lang,
                    groupValue: _selectedLanguage,
                    onChanged: (value) async {
                      final storage = LocalStorageService();
                      await storage.setLanguage(value == 'English' ? 'en' : value!.toLowerCase());
                      setState(() => _selectedLanguage = value!);
                      if (mounted) {
                        Navigator.pop(context);
                        _showSavedSnackBar();
                      }
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  void _showThemeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['Light', 'Dark', 'System']
              .map((theme) {
                final themeMode = switch (theme) {
                  'Dark' => ThemeMode.dark,
                  'System' => ThemeMode.system,
                  _ => ThemeMode.light,
                };
                
                final currentTheme = ref.read(themeModeProvider);
                final isSelected = currentTheme == themeMode;
                
                return RadioListTile<ThemeMode>(
                  title: Text(theme),
                  value: themeMode,
                  groupValue: currentTheme,
                  onChanged: (value) {
                    if (value != null) {
                      ref.read(themeModeProvider.notifier).setTheme(value);
                      if (mounted) {
                        Navigator.pop(context);
                        _showSavedSnackBar();
                      }
                    }
                  },
                );
              })
              .toList(),
        ),
      ),
    );
  }

  void _showCurrencyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Currency'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['USD', 'EUR', 'GBP', 'ZAR', 'ZWL', 'NGN']
              .map((currency) => RadioListTile<String>(
                    title: Text(currency),
                    value: currency,
                    groupValue: _selectedCurrency,
                    onChanged: (value) async {
                      final storage = LocalStorageService();
                      await storage.setCurrency(value!);
                      setState(() => _selectedCurrency = value);
                      if (mounted) {
                        Navigator.pop(context);
                        _showSavedSnackBar();
                      }
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  void _showSavedSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Setting saved successfully'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 2),
      ),
    );
  }
}
