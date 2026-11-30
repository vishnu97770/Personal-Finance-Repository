import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../home/presentation/home_shell.dart';
import '../../settings/presentation/settings_screen.dart';
import 'about_screen.dart';
import 'help_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context, WidgetRef ref, String current) async {
    final controller = TextEditingController(text: current);
    final formKey = GlobalKey<FormState>();
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit name'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (v) => Validators.name(v),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    // Dispose after the dialog's closing animation has finished with it.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (newName == null || newName == current) return;
    try {
      await ref.read(authControllerProvider.notifier).updateUsername(newName);
      if (context.mounted) context.showSnack('Name updated');
    } catch (e) {
      if (context.mounted) context.showError(e);
    }
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'Your data stays saved on this device for the next time you sign in.',
      confirmLabel: 'Sign out',
    );
    if (!ok) return;
    ref.read(homeTabProvider.notifier).select(HomeTab.dashboard);
    await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    void push(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            SurfaceCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: context.colors.primaryContainer,
                    child: Text(
                      user.initials,
                      style: context.textStyles.titleLarge?.copyWith(
                        color: context.colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.displayName, style: context.textStyles.titleLarge),
                        Text(
                          user.email,
                          style: context.textStyles.bodyMedium?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit name',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editName(context, ref, user.displayName),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.lg),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.tune_rounded),
                    title: const Text('Settings'),
                    subtitle: const Text('Currency, budget, appearance, data'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => push(const SettingsScreen()),
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.help_outline_rounded),
                    title: const Text('Help & FAQ'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => push(const HelpScreen()),
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('About'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => push(const AboutScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.lg),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                key: const Key('signOut'),
                leading: Icon(Icons.logout_rounded, color: context.colors.error),
                title: Text('Sign out', style: TextStyle(color: context.colors.error)),
                onTap: () => _signOut(context, ref),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
