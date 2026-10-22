import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_widget_from_html_core/src/widgets/html_flex.dart';

void main() {
  for (final direction in Axis.values) {
    group('$direction', () {
      final scenarios = [
        (
          name: 'infinite child',
          extents: [double.infinity],
          flex: 0,
          spacing: 0.0,
          expected: [300.0],
        ),
        (
          name: 'fixed and explicit flex siblings',
          extents: [40.0, double.infinity, 0.0],
          flex: 3,
          spacing: 10.0,
          expected: [40.0, 60.0, 180.0],
        ),
        (
          name: 'multiple infinite and finite overflow siblings',
          extents: [40.0, double.infinity, double.infinity, 400.0],
          flex: 0,
          spacing: 10.0,
          expected: [40.0, 230 / 102, 230 / 102, 23000 / 102],
        ),
        (
          name: 'no remaining space',
          extents: [300.0, double.infinity],
          flex: 0,
          spacing: 0.0,
          expected: [300.0, 0.0],
        ),
      ];

      for (final scenario in scenarios) {
        testWidgets(scenario.name, (tester) async {
          final children = [
            for (final extent in scenario.extents)
              _UnboundedChild(direction, extent),
          ];
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: SizedBox.fromSize(
                  size: _size(direction, 300),
                  child: HtmlFlex(
                    direction: direction,
                    spacing: scenario.spacing,
                    children: [
                      for (var i = 0; i < children.length; i++)
                        if (scenario.flex > 0 && i == children.length - 1)
                          Expanded(flex: scenario.flex, child: children[i])
                        else
                          children[i],
                    ],
                  ),
                ),
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byType(HtmlFlex)), _size(direction, 300));
          var position = 0.0;
          for (var i = 0; i < children.length; i++) {
            final child = tester.renderObject<_UnboundedRenderBox>(
              find.byWidget(children[i]),
            );
            final expected = scenario.expected[i];
            expect(child.size.isFinite, isTrue);
            expect(
              direction == Axis.horizontal
                  ? child.size.width
                  : child.size.height,
              closeTo(expected, 0.000001),
            );
            final offset = (child.parentData! as FlexParentData).offset;
            expect(offset.dx,
                closeTo(direction == Axis.horizontal ? position : 0, 0.000001));
            expect(offset.dy,
                closeTo(direction == Axis.vertical ? position : 0, 0.000001));
            if (scenario.extents[i].isInfinite) {
              expect(child.mainAxisLimits,
                  [double.infinity, closeTo(expected, 0.000001)]);
            }
            position += expected + scenario.spacing;
          }
        });
      }

      test('dry layout retries with finite constraints', () {
        // Fresh children ensure dry layout exercises its own fallback.
        final child = _UnboundedRenderBox(direction, double.infinity);
        final flex = RenderHtmlFlex(
          direction: direction,
          textDirection: TextDirection.ltr,
          children: [child],
        );
        addTearDown(() {
          flex.dispose();
          child.dispose();
        });

        final constraints = BoxConstraints.tight(_size(direction, 300));
        expect(flex.getDryLayout(constraints), _size(direction, 300));
        expect(child.mainAxisLimits, [double.infinity, 300.0]);
      });
    });
  }
}

Size _size(Axis direction, double extent) =>
    direction == Axis.horizontal ? Size(extent, 20) : Size(20, extent);

class _UnboundedChild extends LeafRenderObjectWidget {
  const _UnboundedChild(this.direction, this.extent);

  final Axis direction;
  final double extent;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _UnboundedRenderBox(direction, extent);
}

class _UnboundedRenderBox extends RenderBox {
  _UnboundedRenderBox(this.direction, this.extent);

  final Axis direction;
  final double extent;
  final mainAxisLimits = <double>[];

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    mainAxisLimits.add(
      direction == Axis.horizontal
          ? constraints.maxWidth
          : constraints.maxHeight,
    );
    return constraints.constrain(_size(direction, extent));
  }

  @override
  void performLayout() => size = computeDryLayout(constraints);

  @override
  void debugAssertDoesMeetConstraints() {
    // Fault injection for production-only invalid child measurements. Keep
    // Flutter's checks enabled for the bounded retry and every finite child.
    if (extent.isInfinite && mainAxisLimits.last.isInfinite) {
      return;
    }
    super.debugAssertDoesMeetConstraints();
  }
}
