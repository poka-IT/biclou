import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/widgets/layout.dart';

/// Temporary screen of a route whose feature is being built.
class StubScreen extends StatelessWidget {
  const StubScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ScreenHeader(title: title, onLeading: context.canPop() ? context.pop : null),
    ),
  );
}
