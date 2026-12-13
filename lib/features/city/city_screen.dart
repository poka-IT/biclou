import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../data/contract/contract.dart';
import '../../domain/nearby.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/location.dart';
import '../../state/session.dart';
import '../../ui/read_future.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../login/sign_out.dart';

/// Choice of the city (contract). Shown on first launch and from settings.
class CityScreen extends ConsumerStatefulWidget {
  const CityScreen({super.key});

  @override
  ConsumerState<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends ConsumerState<CityScreen> {
  bool _locating = false;
  bool _choosing = false;
  String? _message;

  Future<void> _choose(Contract c) async {
    // A second tap while the first choice runs would run both.
    if (_choosing) return;
    _choosing = true;
    try {
      final session = ref.read(sessionControllerProvider);
      final previous = ref.read(cityChoiceProvider);
      if (session is SignedIn && session.contract != c.name) {
        final l = L10n.of(context);
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l.cityChangeTitle),
            content: Text(l.cityChangeBody(session.contract)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.cityChangeConfirm),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        await signOutAndForget(ref);
      } else if (previous != null && previous != c.name) {
        // A web login started in the previous city must not carry over.
        await ref.read(webLoginCookiesProvider).clear();
      }
      if (!mounted) return;
      await ref.read(cityChoiceProvider.notifier).choose(c.name);
      if (mounted) context.go('/map');
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'city.choose');
      log.failure('city', f);
      if (mounted) showFailureSnack(context, f);
    } finally {
      _choosing = false;
    }
  }

  Future<void> _useLocation(List<Contract> contracts) async {
    final l = L10n.of(context);
    setState(() {
      _locating = true;
      _message = null;
    });
    try {
      final loc = await ref
          .readFuture(userLocationProvider.future)
          .timeout(const Duration(seconds: 12));
      final nearest = nearestContract(contracts, loc.position);
      log.i('city', 'nearest by location', {'contract': nearest?.name});
      if (nearest != null) {
        await _choose(nearest);
      } else if (mounted) {
        setState(() => _message = l.cityNoneNearby);
      }
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'city.locate');
      log.failure('city', f);
      if (mounted) {
        setState(
          () => _message = f.kind == FailureKind.location ? l.noLocationBody : l.cityLocateFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final contracts = ref.watch(contractsProvider);
    final network = ref.watch(networkContractsProvider);
    final current = ref.watch(cityChoiceProvider);
    return Scaffold(
      appBar: current == null ? null : AppBar(),
      body: SafeArea(
        child: contracts == null
            ? network.hasError
                  ? FailureView(
                      failure: AppFailure.from(network.error!),
                      onRetry: () => ref.invalidate(networkContractsProvider),
                    )
                  : const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(Space.page, Space.xxl, Space.page, Space.xxl),
                children: [
                  if (current == null) ...[
                    Image.asset(
                      'assets/brand/logo.png',
                      width: 72,
                      height: 72,
                      alignment: Alignment.centerLeft,
                    ),
                    const SizedBox(height: Space.l),
                  ],
                  Text(l.cityTitle, style: TextStyles.screenTitle),
                  const SizedBox(height: Space.s),
                  Text(l.cityIntro, style: TextStyles.body.copyWith(color: Palette.text2)),
                  const SizedBox(height: Space.xl),
                  FilledButton.icon(
                    onPressed: _locating ? null : () => _useLocation(contracts),
                    icon: _locating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.locateFixed, size: 20),
                    label: Text(l.cityUseLocation),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: Space.m),
                    Text(_message!, style: TextStyles.secondary.copyWith(color: Palette.electric)),
                  ],
                  const SizedBox(height: Space.xl),
                  for (final c in contracts)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(c.displayName, style: TextStyles.rowTitle),
                      subtitle: Text(
                        c.supportsAccounts ? c.cityName : '${c.cityName} · ${l.cityMapOnly}',
                        style: TextStyles.secondary,
                      ),
                      trailing: c.name == current
                          ? const Icon(LucideIcons.circleCheck, color: Palette.brick)
                          : const Icon(LucideIcons.chevronRight, color: Palette.text2),
                      onTap: () => _choose(c),
                    ),
                ],
              ),
      ),
    );
  }
}
