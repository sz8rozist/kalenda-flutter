import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/flash.dart';
import '../../../shared/ui/app_logo.dart';
import '../viewmodel/staff_session_viewmodel.dart';
import 'staff_account_pages.dart';

/// Belépés vállalkozóként / munkatársként (View): a bejelentkezést a [StaffLoginViewModel] végzi. A design szerint
/// márkaszínű fejléc a logóval, alatta lekerekített panel az űrlappal.
class StaffLoginPage extends ConsumerStatefulWidget {
  const StaffLoginPage({super.key});

  @override
  ConsumerState<StaffLoginPage> createState() => _StaffLoginPageState();
}

class _StaffLoginPageState extends ConsumerState<StaffLoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => ref.read(staffLoginProvider.notifier).signIn(_email.text, _password.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    listenFlash(ref, context, staffLoginProvider.select((s) => s.flash));
    final busy = ref.watch(staffLoginProvider.select((s) => s.busy));

    return Scaffold(
      backgroundColor: AppColors.brand,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 36, 24, 40),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppLogo(size: 52, onBrand: true),
                  const SizedBox(height: 18),
                  Text(l10n.appTitle, style: theme.textTheme.headlineLarge?.copyWith(color: Colors.white)),
                  const SizedBox(height: 6),
                  Text(l10n.splashTagline, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.onBrandMuted)),
                ],
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppDimens.radiusLarge)),
              ),
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                  children: [
                    Text(l10n.signIn, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username, AutofillHints.email],
                      decoration: InputDecoration(labelText: l10n.email, prefixIcon: const Icon(Icons.mail_outline_rounded)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(labelText: l10n.password, prefixIcon: const Icon(Icons.lock_outline_rounded)),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => showForgotPasswordDialog(context, ref, initialEmail: _email.text),
                        child: Text(l10n.forgotPassword),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(onPressed: busy ? null : _submit, child: Text(l10n.signIn)),
                    const SizedBox(height: 20),
                    Center(
                      child: TextButton(onPressed: () => context.push('/staff/register'), child: Text(l10n.registerBusinessLink)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
