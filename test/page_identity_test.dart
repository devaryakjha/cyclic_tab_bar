import 'package:cyclic_tab_bar/cyclic_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  TabController controller, {
  required bool loop,
  bool keyed = false,
  List<String> order = const ['A', 'B', 'C'],
}) {
  return MaterialApp(
    home: Scaffold(
      body: CyclicTabBarView(
        controller: controller,
        loop: loop,
        children: [
          for (final name in order)
            _Draft(name, key: keyed ? ValueKey(name) : null),
        ],
      ),
    ),
  );
}

class _Draft extends StatefulWidget {
  const _Draft(this.name, {super.key});
  final String name;

  @override
  State<_Draft> createState() => _DraftState();
}

class _DraftState extends State<_Draft> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return TextField(decoration: InputDecoration(labelText: widget.name));
  }
}

void main() {
  for (final initial in [false, true]) {
    testWidgets('drafts stay with their tabs when loop changes from $initial', (
      tester,
    ) async {
      final controller = TabController(length: 3, vsync: tester);
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(controller, loop: initial));
      for (var i = 0; i < 3; i++) {
        controller.animateTo(i);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'draft $i');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      }
      controller.animateTo(1);
      await tester.pumpAndSettle();
      for (final loop in [!initial, initial]) {
        await tester.pumpWidget(_app(controller, loop: loop));
        await tester.pumpAndSettle();
        for (final i in [1, 2, 1, 0, 1]) {
          controller.animateTo(i);
          await tester.pumpAndSettle();
          expect(find.text(['A', 'B', 'C'][i]), findsOneWidget);
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .controller
                .text,
            'draft $i',
          );
        }
      }
    });
  }
  testWidgets('a keyed page keeps its draft after reordering', (tester) async {
    final controller = TabController(length: 3, vsync: tester, initialIndex: 1);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller, loop: true, keyed: true));
    await tester.enterText(find.byType(TextField), 'notes for B');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _app(controller, loop: true, keyed: true, order: ['B', 'A', 'C']),
    );
    await tester.pumpAndSettle();
    expect(find.text('notes for B'), findsNothing);
    controller.animateTo(0);
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
    expect(find.text('notes for B'), findsOneWidget);
  });
  testWidgets('a visible loop preview picks up a replacement builder', (
    tester,
  ) async {
    final controller = TabController(length: 3, vsync: tester);
    addTearDown(controller.dispose);
    Widget build(String label) => MaterialApp(
      home: Scaffold(
        body: CyclicTabBarView(
          controller: controller,
          viewportFraction: 0.7,
          loop: true,
          loopSentinelBuilder: (context, index) => Text('$label $index'),
          children: const [Text('A'), Text('B'), Text('C')],
        ),
      ),
    );
    await tester.pumpWidget(build('before'));
    expect(find.text('before 2'), findsOneWidget);
    await tester.pumpWidget(build('after'));
    await tester.pumpAndSettle();
    expect(find.text('after 2'), findsOneWidget);
    expect(find.text('before 2'), findsNothing);
    expect(controller.index, 0);
  });
}
