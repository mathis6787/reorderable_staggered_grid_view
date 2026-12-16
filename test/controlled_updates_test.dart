import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_staggered_grid_view/reorderable_staggered_grid_view.dart';

void main() {
  testWidgets('same-count size and child updates retain the card state', (
    tester,
  ) async {
    final harness = _GridHarnessState();
    await tester.pumpWidget(_app(harness));
    await tester.pumpAndSettle();
    final probe = find.byKey(const ValueKey('probe-a'));
    final originalState = tester.state(probe);
    await tester.tap(probe);
    await tester.pump();
    expect(find.text('A:1'), findsOneWidget);
    expect(tester.getSize(probe), const Size(100, 100));

    harness.update(() {
      harness.entries[0] = const _Entry('a', 'Updated A', cells: 2);
    });
    await tester.pumpAndSettle();

    expect(find.text('Updated A:1'), findsOneWidget);
    expect(tester.state(probe), same(originalState));
    expect(tester.getSize(probe), const Size(200, 200));
  });

  testWidgets('same-count external order updates retain each card state', (
    tester,
  ) async {
    final harness = _GridHarnessState();
    await tester.pumpWidget(_app(harness));
    await tester.pumpAndSettle();
    final probeA = find.byKey(const ValueKey('probe-a'));
    final originalState = tester.state(probeA);

    harness.update(() {
      harness.entries = [
        harness.entries[1],
        harness.entries[0],
        harness.entries[2]
      ];
    });
    await tester.pumpAndSettle();

    expect(tester.state(probeA), same(originalState));
    expect(tester.getTopLeft(find.byKey(const ValueKey('probe-b'))).dx, 0);
    expect(tester.getTopLeft(probeA).dx, 100);
  });

  testWidgets(
      'dropping after a data update uses current data and owns its list', (
    tester,
  ) async {
    final harness = _GridHarnessState();
    await tester.pumpWidget(_app(harness));
    await tester.pumpAndSettle();
    final target = tester.getCenter(find.byKey(const ValueKey('probe-c')));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('probe-a'))),
      kind: PointerDeviceKind.mouse,
    );
    await gesture.moveBy(const Offset(12, 0));
    await tester.pump();
    expect(harness.dragStarts, 1);

    const updated = _Entry('a', 'Current A');
    harness.update(() => harness.entries[0] = updated);
    await tester.pump();
    await gesture.moveTo(target);
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(harness.acceptedData, same(updated));
    expect(harness.acceptedIndex, 2);
    expect(harness.suppliedItems.map((item) => item.data!.id), ['a', 'b', 'c']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing the source during a drag safely refuses the drop', (
    tester,
  ) async {
    final harness = _GridHarnessState();
    await tester.pumpWidget(_app(harness));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('probe-a'))),
      kind: PointerDeviceKind.mouse,
    );
    await gesture.moveBy(const Offset(12, 0));
    await tester.pump();
    harness.update(() => harness.entries.removeAt(0));
    await tester.pump();
    await gesture
        .moveTo(tester.getCenter(find.byKey(const ValueKey('probe-c'))));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(harness.acceptedData, isNull);
    expect(tester.takeException(), isNull);
  });
}

Widget _app(_GridHarnessState state) => MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 400, height: 400, child: _GridHarness(state)),
      ),
    );

class _GridHarness extends StatefulWidget {
  const _GridHarness(this.state);

  final _GridHarnessState state;

  @override
  // Keep the test-owned state so probes can verify identity after layout updates.
  // ignore: no_logic_in_create_state
  State<_GridHarness> createState() => state;
}

class _GridHarnessState extends State<_GridHarness> {
  List<_Entry> entries = [
    const _Entry('a', 'A'),
    const _Entry('b', 'B'),
    const _Entry('c', 'C'),
  ];
  final animationKeys = <String, GlobalKey>{
    'a': GlobalKey(),
    'b': GlobalKey(),
    'c': GlobalKey(),
  };
  late List<ReorderableStaggeredGridViewItem<_Entry>> suppliedItems;
  _Entry? acceptedData;
  int? acceptedIndex;
  int dragStarts = 0;

  void update(VoidCallback mutate) => setState(mutate);

  @override
  Widget build(BuildContext context) {
    suppliedItems = List.unmodifiable([
      for (final entry in entries)
        ReorderableStaggeredGridViewItem<_Entry>(
          data: entry,
          animationKey: animationKeys[entry.id]!,
          crossAxisCellCount: entry.cells,
          mainAxisCellCount: entry.cells,
          child: _Probe(key: ValueKey('probe-${entry.id}'), label: entry.label),
        ),
    ]);
    return ReorderableStaggeredGridView(
      crossAxisCount: 4,
      items: suppliedItems,
      onDragStarted: () => dragStarts++,
      onAcceptWithDetails: (details, index) {
        acceptedData = details.data as _Entry;
        acceptedIndex = index;
      },
    );
  }
}

class _Entry {
  const _Entry(this.id, this.label, {this.cells = 1});

  final String id;
  final String label;
  final int cells;
}

class _Probe extends StatefulWidget {
  const _Probe({super.key, required this.label});

  final String label;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => setState(() => taps++),
        child: ColoredBox(
          color: Colors.blue,
          child: Center(child: Text('${widget.label}:$taps')),
        ),
      );
}
