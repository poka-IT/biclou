import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../data/auth/identity_store.dart';
import '../../data/auth/keycloak_client.dart';
import '../../data/contract/contract.dart';
import '../../domain/account_login.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/services.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../account/links.dart';

/// E-mail and 6-digit code for the current city's contract. The other ways
/// in (forgotten code, new account, identity providers, anything Keycloak
/// asks for) go through the web view of `/login/web`. Pops back to where it
/// came from once signed in (`true`), or goes to the account tab.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  bool _obscure = true;
  bool _busy = false;
  LoginIdIssue? _emailIssue;
  CodeIssue? _codeIssue;
  LoginRefused? _refusal;
  AppFailure? _failure;

  /// Why the previous session ended, when it was not the user's choice.
  SessionEnd? _ended;

  @override
  void initState() {
    super.initState();
    _email.text = ref.read(signInServiceProvider).lastEmail ?? '';
    final city = ref.read(cityChoiceProvider);
    final ended = city == null ? null : ref.read(identityStoreProvider).lastEnd(city);
    // Another device or a locked account: the refusal card explains it,
    // with what to do.
    _refusal = switch (ended) {
      SessionEnd.otherDevice => const LoginRefused(LoginRefusal.otherDevice),
      SessionEnd.locked => const LoginRefused(LoginRefusal.locked),
      _ => null,
    };
    _ended = ended == SessionEnd.signedOut || _refusal != null ? null : ended;
    if (ref.read(sessionControllerProvider) is SignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _leave());
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _leave() {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/account');
    }
  }

  Future<void> _submit(Contract contract) async {
    if (_busy) return;
    setState(() {
      _emailIssue = checkLoginId(_email.text);
      _codeIssue = checkCode(_code.text);
      _refusal = null;
      _failure = null;
      _ended = null;
    });
    if (_emailIssue != null || _codeIssue != null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .signInWithCode(
            contract: contract,
            email: _email.text.trim(),
            code: normalizeCode(_code.text),
          );
      TextInput.finishAutofillContext();
      log.i('auth', 'login screen: signed in', {'method': 'code'});
      _leave();
    } on LoginRefused catch (r) {
      log.i('auth', 'login screen: refused', {'reason': r.reason.name});
      if (!mounted) return;
      setState(() => _refusal = r);
      if (r.reason == LoginRefusal.needsBrowser) await _openWeb(WebLoginMode.signIn);
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'login');
      log.failure('auth', f, 'login failed');
      if (mounted) setState(() => _failure = f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openWeb(WebLoginMode mode, {String? idp}) async {
    final location = Uri(
      path: '/login/web',
      queryParameters: {'mode': mode.name, 'idp': ?idp},
    ).toString();
    final ok = await context.push<bool>(location);
    if (ok == true) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    return Scaffold(
      body: SafeArea(
        child: switch (contract) {
          null => const Center(child: CircularProgressIndicator()),
          final c when !c.supportsAccounts => _mapOnly(context, l, c),
          final c => _form(context, l, c),
        },
      ),
    );
  }

  Widget _header(BuildContext context, L10n l) => ScreenHeader(
    title: l.loginTitle,
    padding: EdgeInsets.zero,
    onLeading: context.canPop() ? () => context.pop(false) : null,
    leadingTooltip: l.close,
  );

  Widget _mapOnly(BuildContext context, L10n l, Contract c) => ListView(
    padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, Space.xxl),
    children: [
      _header(context, l),
      EmptyState(
        icon: LucideIcons.map,
        title: l.loginMapOnlyTitle(c.cityName),
        body: l.loginMapOnlyBody(c.displayName),
        action: OutlinedButton(
          onPressed: () => context.push('/city'),
          child: Text(l.loginChangeCity),
        ),
      ),
    ],
  );

  Widget _form(BuildContext context, L10n l, Contract c) {
    final brand = c.displayName;
    final providers = identityProviders(c);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, Space.xxl),
      children: [
        _header(context, l),
        const SizedBox(height: Space.xl),
        Row(
          children: [
            Image.asset('assets/brand/logo.png', width: 48, height: 48),
            const SizedBox(width: Space.m),
            Expanded(
              child: Text(
                l.loginIntro(brand),
                style: TextStyles.body.copyWith(color: Palette.text2),
              ),
            ),
          ],
        ),
        if (c.inMaintenance) ...[
          const SizedBox(height: Space.l),
          TintedBanner(
            icon: LucideIcons.wrench,
            title: l.loginMaintenance(brand),
            color: Palette.warning,
          ),
        ],
        if (_ended case final ended?) ...[
          const SizedBox(height: Space.l),
          TintedBanner(
            icon: LucideIcons.logOut,
            title: ended == SessionEnd.credentialsChanged
                ? l.loginEndedCodeChanged
                : l.loginEndedExpired,
            color: Palette.docks,
          ),
        ],
        const SizedBox(height: Space.xl),
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('login.email'),
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.email, AutofillHints.username],
                decoration: InputDecoration(
                  labelText: l.loginEmail,
                  errorText: switch (_emailIssue) {
                    LoginIdIssue.empty => l.loginEmailEmpty,
                    LoginIdIssue.invalid => l.loginEmailInvalid,
                    null => null,
                  },
                ),
                onChanged: (_) => _emailIssue == null ? null : setState(() => _emailIssue = null),
                onSubmitted: (_) => _codeFocus.requestFocus(),
              ),
              const SizedBox(height: Space.m),
              TextField(
                key: const Key('login.code'),
                controller: _code,
                focusNode: _codeFocus,
                enabled: !_busy,
                obscureText: _obscure,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                // The code is a permanent secret (docs/api.md §2.2), saved by
                // password managers: a password, not an SMS one-time code.
                autofillHints: const [AutofillHints.password],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: TextStyles.body.copyWith(
                  letterSpacing: 4,
                  fontFeatures: TextStyles.tabular.fontFeatures,
                ),
                decoration: InputDecoration(
                  labelText: l.loginCode,
                  errorText: switch (_codeIssue) {
                    CodeIssue.empty => l.loginCodeEmpty,
                    CodeIssue.notSixDigits => l.loginCodeInvalid,
                    null => null,
                  },
                  suffixIcon: IconButton(
                    tooltip: _obscure ? l.loginShowCode : l.loginHideCode,
                    icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff, size: 20),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                onChanged: (_) => _codeIssue == null ? null : setState(() => _codeIssue = null),
                onSubmitted: (_) => _submit(c),
              ),
            ],
          ),
        ),
        if (_refusal != null) ...[
          const SizedBox(height: Space.l),
          _RefusalCard(
            refusal: _refusal!,
            contract: c,
            onResetCode: () => _openWeb(WebLoginMode.resetCode),
            onBrowser: () => _openWeb(WebLoginMode.signIn),
          ),
        ],
        if (_failure != null) ...[
          const SizedBox(height: Space.l),
          FailureBanner(failure: _failure!, brand: brand),
        ],
        const SizedBox(height: Space.xl),
        FilledButton(
          key: const Key('login.submit'),
          onPressed: _busy ? null : () => _submit(c),
          child: _busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : Text(l.signIn),
        ),
        const SizedBox(height: Space.s),
        Center(
          child: TextButton(
            onPressed: _busy ? null : () => _openWeb(WebLoginMode.resetCode),
            child: Text(l.loginForgotCode),
          ),
        ),
        const SizedBox(height: Space.l),
        for (final p in providers) ...[
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _openWeb(WebLoginMode.signIn, idp: p.alias),
            icon: const Icon(LucideIcons.logIn, size: 18),
            label: Text(l.loginWithProvider(p.label)),
          ),
          const SizedBox(height: Space.m),
        ],
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _openWeb(WebLoginMode.register),
          icon: const Icon(LucideIcons.userPlus, size: 18),
          label: Text(l.loginCreateAccount),
        ),
        const SizedBox(height: Space.m),
        Center(
          child: TextButton(
            onPressed: _busy ? null : () => _openWeb(WebLoginMode.signIn),
            child: Text(l.loginOtherMethods),
          ),
        ),
        const SizedBox(height: Space.l),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(LucideIcons.shieldCheck, size: 16, color: Palette.muted),
            const SizedBox(width: Space.s),
            Expanded(child: Text(l.loginPrivacy(brand), style: TextStyles.secondary)),
          ],
        ),
      ],
    );
  }
}

/// What a refused login means and what the user can do about it.
class _RefusalCard extends StatelessWidget {
  const _RefusalCard({
    required this.refusal,
    required this.contract,
    required this.onResetCode,
    required this.onBrowser,
  });

  final LoginRefused refusal;
  final Contract contract;
  final VoidCallback onResetCode;
  final VoidCallback onBrowser;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final phone = contract.supportPhone;
    final message = refusal.message?.trim();
    final (IconData icon, String title, String body) = switch (refusal.reason) {
      LoginRefusal.badCredentials => (
        LucideIcons.circleAlert,
        l.loginBadCredentialsTitle,
        l.loginBadCredentialsBody,
      ),
      LoginRefusal.otherDevice => (
        LucideIcons.smartphone,
        l.loginOtherDeviceTitle,
        l.loginOtherDeviceBody(contract.displayName),
      ),
      LoginRefusal.needsBrowser => (
        LucideIcons.globe,
        l.loginNeedsBrowserTitle,
        l.loginNeedsBrowserBody,
      ),
      LoginRefusal.locked => (LucideIcons.lock, l.loginLockedTitle, l.loginLockedBody),
    };
    final callSupport = phone == null || phone.isEmpty
        ? null
        : TextButton.icon(
            onPressed: () => openExternal(context, phoneUri(phone)),
            icon: const Icon(LucideIcons.phone, size: 18),
            label: Text(l.loginCallSupport),
          );
    return Container(
      key: Key('login.refusal.${refusal.reason.name}'),
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: Color.alphaBlend(Palette.danger.withValues(alpha: 0.08), Palette.card),
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: Palette.danger.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Palette.danger),
              const SizedBox(width: Space.m),
              Expanded(child: Text(title, style: TextStyles.bodyStrong)),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(body, style: TextStyles.body.copyWith(color: Palette.text2)),
          if (refusal.reason == LoginRefusal.otherDevice) ...[
            const SizedBox(height: Space.m),
            Text(l.loginOtherDeviceHow, style: TextStyles.bodyStrong),
            for (final step in [
              l.loginOtherDeviceStep1,
              l.loginOtherDeviceStep2,
              l.loginOtherDeviceStep3,
              if (callSupport != null) l.loginOtherDeviceStep4,
            ])
              Padding(
                padding: const EdgeInsets.only(top: Space.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('·  ', style: TextStyles.body.copyWith(color: Palette.text2)),
                    Expanded(
                      child: Text(step, style: TextStyles.body.copyWith(color: Palette.text2)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: Space.s),
            Text(l.loginOtherDeviceRetry, style: TextStyles.secondary),
          ],
          if (message != null &&
              message.isNotEmpty &&
              refusal.reason != LoginRefusal.otherDevice) ...[
            const SizedBox(height: Space.s),
            Text(l.loginServerMessage(message), style: TextStyles.secondary),
          ],
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            children: [
              if (refusal.reason == LoginRefusal.otherDevice)
                TextButton.icon(
                  onPressed: () => openExternal(context, deviceActivityUrl),
                  icon: const Icon(LucideIcons.monitorSmartphone, size: 18),
                  label: Text(l.loginDevicesAction),
                ),
              if (refusal.reason == LoginRefusal.needsBrowser)
                TextButton.icon(
                  onPressed: onBrowser,
                  icon: const Icon(LucideIcons.globe, size: 18),
                  label: Text(l.loginNeedsBrowserAction),
                ),
              if (refusal.reason != LoginRefusal.needsBrowser)
                TextButton.icon(
                  onPressed: onResetCode,
                  icon: const Icon(LucideIcons.keyRound, size: 18),
                  label: Text(l.loginForgotCode),
                ),
              if (refusal.reason == LoginRefusal.otherDevice ||
                  refusal.reason == LoginRefusal.locked)
                ?callSupport,
            ],
          ),
        ],
      ),
    );
  }
}
