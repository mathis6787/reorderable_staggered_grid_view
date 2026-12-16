import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_staggered_grid_view/reorderable_staggered_grid_view.dart';

void main() {
  testWidgets(
      'cell-sized cards retain proportions and state across width, span and order changes',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var width = 600.0;
    var span = 1;
    var reversed = false;
    late StateSetter update;
    final keys = {
      for (final id in ['a', 'b', 'c', 'd']) id: GlobalKey()
    };
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
      update = setState;
      final ids = reversed ? ['b', 'a', 'c', 'd'] : ['a', 'b', 'c', 'd'];
      return SizedBox(
          width: width,
          height: 300,
          child: ReorderableStaggeredGridView(
            crossAxisCount: 3,
            items: [
              for (final id in ids)
                ReorderableStaggeredGridViewItem(
                  data: id,
                  animationKey: keys[id]!,
                  crossAxisCellCount: id == 'a' ? span : 1,
                  mainAxisCellCount: id == 'a' ? span : 1,
                  startingOffset: Offset.zero,
                  child: _Probe(key: ValueKey(id)),
                )
            ],
          ));
    }))));
    await tester.pumpAndSettle();
    final probe = find.byKey(const ValueKey('a'));
    final originalState = tester.state(probe);
    expect(tester.getSize(probe), const Size(200, 200));
    await tester.tap(probe);
    update(() {
      width = 900;
      span = 2;
    });
    await tester.pumpAndSettle();
    expect(tester.getSize(probe), const Size(600, 600));
    expect(tester.state(probe), same(originalState));
    expect(find.text('1'), findsOneWidget);
    update(() {
      reversed = true;
    });
    await tester.pumpAndSettle();
    expect(tester.state(probe), same(originalState));
    expect(tester.getSize(probe), const Size(600, 600));
    await tester.drag(find.byType(Scrollable), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

class _Probe extends StatefulWidget {
  const _Probe({super.key});
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int count = 0;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          count++;
        }),
        child: ColoredBox(
            color: Colors.blue, child: Center(child: Text('$count'))),
      );
}
