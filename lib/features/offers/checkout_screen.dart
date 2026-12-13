import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/log/log.dart';
import '../../domain/purchase.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/layout.dart';
import 'card_flow.dart';

/// The Worldline hosted page where the user types the card. Pops `true`
/// once the page navigates to the return URL, `false` when the user closes
/// it. Neither the URLs nor anything typed in the page are logged.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.args});

  final CheckoutArgs args;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late final WebViewController _controller;
  var _progress = 0;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (request.isMainFrame && _isReturn(request.url)) {
              _finish(true);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          // Some platforms report a redirect only here.
          onPageStarted: (url) {
            if (_isReturn(url)) _finish(true);
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url != null && _isReturn(url)) _finish(true);
          },
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
        ),
      )
      ..loadRequest(widget.args.url);
  }

  bool _isReturn(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && isCheckoutReturn(uri, widget.args.returnUrl);
  }

  void _finish(bool cameBack) {
    if (_done || !mounted) return;
    _done = true;
    log.i('pay', cameBack ? 'checkout page came back' : 'checkout page closed');
    context.pop(cameBack);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(false);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: l.payCardTitle,
                onLeading: () => _finish(false),
                leadingTooltip: l.payCardClose,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.s),
                child: Row(
                  children: [
                    const Icon(LucideIcons.lock, size: 16, color: Palette.success),
                    const SizedBox(width: Space.s),
                    Expanded(child: Text(l.payCardSecure, style: TextStyles.secondary)),
                  ],
                ),
              ),
              if (_progress < 100)
                LinearProgressIndicator(
                  value: _progress == 0 ? null : _progress / 100,
                  minHeight: 2,
                ),
              Expanded(child: WebViewWidget(controller: _controller)),
            ],
          ),
        ),
      ),
    );
  }
}
