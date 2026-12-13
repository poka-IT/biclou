import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../data/auth/keycloak_client.dart';
import '../../domain/account_login.dart';
import '../../domain/web_login_policy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/services.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../account/links.dart';

/// The Keycloak pages in a web view: forgotten code, registration,
/// identity providers (`kc_idp_hint`), and whatever the headless login
/// cannot answer (`LoginRefusal.needsBrowser`). The redirect URI is
/// intercepted, never loaded, and its code exchanged by
/// `SessionController.completeWebLogin`. Other links leave for the browser.
/// Pops with `true` once signed in.
class WebLoginScreen extends ConsumerStatefulWidget {
  const WebLoginScreen({super.key, this.mode = WebLoginMode.signIn, this.idpHint});

  final WebLoginMode mode;

  /// Broker alias (`toulouse-tisseo`) to skip the login page.
  final String? idpHint;

  @override
  ConsumerState<WebLoginScreen> createState() => _WebLoginScreenState();
}

class _WebLoginScreenState extends ConsumerState<WebLoginScreen> {
  WebViewController? _controller;
  AuthorizationRequest? _request;
  bool _loading = true;
  bool _finishing = false;
  bool _loadFailed = false;
  bool _unavailable = false;
  String? _refusedMessage;
  AppFailure? _failure;
  String _deviceScript = '';

  /// Asks for an offline session until the client refuses the scope.
  bool _offline = true;

  @override
  void initState() {
    super.initState();
    _open();
  }

  void _open() {
    final contract = ref.read(currentContractProvider);
    // No platform implementation (widget tests, desktop): nothing to show.
    if (contract == null || WebViewPlatform.instance == null) {
      _unavailable = true;
      return;
    }
    final request = ref
        .read(keycloakClientProvider)
        .authorizationRequest(
          contract,
          idpHint: widget.idpHint,
          prompt: webLoginPrompt(widget.mode),
          offline: _offline,
        );
    _request = request;
    _deviceScript = deviceIdScript(ref.read(signInServiceProvider).deviceId());
    log.i('auth', 'web login opened', {'mode': widget.mode.name, 'idp': widget.idpHint});
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (r) => _navigate(r.url, mainFrame: r.isMainFrame),
          onPageStarted: (url) {
            if (_intercept(url)) return;
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (url) {
            if (!mounted) return;
            setState(() => _loading = false);
            if (Uri.tryParse(url)?.host == request.url.host) {
              unawaited(_controller?.runJavaScript(_deviceScript).catchError((Object _) {}));
            }
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url != null) _intercept(url);
          },
          onWebResourceError: (e) {
            if (e.isForMainFrame ?? true) {
              log.w(
                'auth',
                'web login page failed',
                data: {'type': e.errorType?.name, 'errorCode': e.errorCode},
              );
              if (mounted && !_finishing) setState(() => _loadFailed = true);
            }
          },
        ),
      )
      ..loadRequest(request.url);
  }

  /// Keeps the web view on the login pages of the operator and of its
  /// identity providers ([webLoginNavigation]): the redirect URI ends the
  /// login, any other link opens outside the app.
  NavigationDecision _navigate(String url, {required bool mainFrame}) {
    final request = _request;
    final uri = Uri.tryParse(url);
    if (request == null || uri == null) return NavigationDecision.prevent;
    switch (webLoginNavigation(uri, redirectUri: request.redirectUri, mainFrame: mainFrame)) {
      case WebLoginNavigation.finish:
        _intercept(url);
        return NavigationDecision.prevent;
      case WebLoginNavigation.load:
        return NavigationDecision.navigate;
      case WebLoginNavigation.outside:
        // Host only: the query may carry login state.
        log.i('auth', 'web login link opened outside', {'scheme': uri.scheme, 'host': uri.host});
        if (mounted) unawaited(openExternal(context, uri));
        return NavigationDecision.prevent;
    }
  }

  /// Whether [url] is the redirect URI; if so, finishes the login once.
  bool _intercept(String url) {
    final request = _request;
    final uri = Uri.tryParse(url);
    if (request == null || uri == null || !request.isRedirect(uri)) return false;
    if (_offline && isScopeRefusal(uri)) {
      // This contract's client grants no offline session: ask again.
      log.w('auth', 'offline_access refused in the web login, base scope');
      _offline = false;
      scheduleMicrotask(() {
        if (mounted) _reload();
      });
      return true;
    }
    if (!_finishing) unawaited(_finish(request, uri));
    return true;
  }

  Future<void> _finish(AuthorizationRequest request, Uri redirect) async {
    setState(() {
      _finishing = true;
      _refusedMessage = null;
      _failure = null;
    });
    try {
      await ref.read(sessionControllerProvider.notifier).completeWebLogin(request, redirect);
      log.i('auth', 'login screen: signed in', {'method': 'web', 'mode': widget.mode.name});
      if (mounted) context.pop(true);
    } on LoginRefused catch (r) {
      log.i('auth', 'web login refused', {'reason': r.reason.name});
      if (mounted) setState(() => _refusedMessage = r.message ?? '');
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'web login');
      log.failure('auth', f, 'web login failed');
      if (mounted) setState(() => _failure = f);
    }
  }

  void _reload() {
    setState(() {
      _loadFailed = false;
      _refusedMessage = null;
      _failure = null;
      _finishing = false;
      _unavailable = false;
      _loading = true;
      _open();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final brand = ref.watch(currentContractProvider)?.displayName;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: widget.mode == WebLoginMode.register
                  ? l.loginWebRegisterTitle
                  : l.loginWebTitle,
              onLeading: () => context.pop(false),
              leadingTooltip: l.close,
            ),
            if (widget.mode == WebLoginMode.resetCode && !_unavailable)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.m),
                child: TintedBanner(
                  icon: LucideIcons.keyRound,
                  title: l.loginWebResetHint,
                  color: Palette.docks,
                ),
              ),
            if (_loading && !_unavailable && !_finishing)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(child: _body(l, brand)),
          ],
        ),
      ),
    );
  }

  Widget _body(L10n l, String? brand) {
    if (_unavailable) {
      return EmptyState(icon: LucideIcons.globe, title: l.loginWebUnavailable);
    }
    if (_failure != null) {
      return FailureView(failure: _failure!, brand: brand, onRetry: _reload);
    }
    if (_refusedMessage != null) {
      return EmptyState(
        icon: LucideIcons.circleAlert,
        title: l.loginWebRefused,
        body: _refusedMessage!.isEmpty ? null : l.loginServerMessage(_refusedMessage!),
        action: FilledButton.icon(
          onPressed: _reload,
          icon: const Icon(LucideIcons.rotateCw, size: 18),
          label: Text(l.retry),
        ),
      );
    }
    if (_finishing) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: Space.l),
            Text(l.loginWebFinishing, style: TextStyles.body),
          ],
        ),
      );
    }
    if (_loadFailed) {
      return EmptyState(
        icon: LucideIcons.wifiOff,
        title: l.loginWebLoadFailed,
        action: FilledButton.icon(
          onPressed: _reload,
          icon: const Icon(LucideIcons.rotateCw, size: 18),
          label: Text(l.retry),
        ),
      );
    }
    return WebViewWidget(controller: _controller!);
  }
}
