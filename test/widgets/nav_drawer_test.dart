import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

void main() {
  Widget buildTestApp({Map<String, WidgetBuilder>? routes}) {
    return MaterialApp(
      home: const Scaffold(
        drawer: NavDrawer(),
        body: Text('Home screen'),
      ),
      routes: routes ?? <String, WidgetBuilder>{},
    );
  }

  Future<void> openDrawer(WidgetTester tester) async {
    final ScaffoldState scaffoldState =
        tester.state<ScaffoldState>(find.byType(Scaffold));

    scaffoldState.openDrawer();
    await tester.pumpAndSettle();
  }

  testWidgets('NavDrawer displays visible navigation options',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await openDrawer(tester);

    expect(find.text('Southsea Cinema'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Basket'), findsOneWidget);
    expect(find.text('My Settings'), findsOneWidget);
  });

  testWidgets('NavDrawer close button closes the drawer',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await openDrawer(tester);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsNothing);
  });

  testWidgets('NavDrawer Home option navigates to home',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/',
        routes: <String, WidgetBuilder>{
          '/': (BuildContext context) {
            return const Scaffold(
              drawer: NavDrawer(),
              body: Text('Home destination'),
            );
          },
        },
      ),
    );
    await openDrawer(tester);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('Home destination'), findsOneWidget);
  });

  testWidgets('NavDrawer Basket option navigates to basket',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        routes: <String, WidgetBuilder>{
          '/basket': (BuildContext context) {
            return const Scaffold(
              body: Text('Basket destination'),
            );
          },
        },
      ),
    );
    await openDrawer(tester);

    await tester.tap(find.text('My Basket'));
    await tester.pumpAndSettle();

    expect(find.text('Basket destination'), findsOneWidget);
  });

  testWidgets('NavDrawer Settings option navigates to settings',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        routes: <String, WidgetBuilder>{
          '/settings': (BuildContext context) {
            return const Scaffold(
              body: Text('Settings destination'),
            );
          },
        },
      ),
    );
    await openDrawer(tester);

    await tester.tap(find.text('My Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings destination'), findsOneWidget);
  });
}
