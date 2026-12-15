import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/presentation/widgets/budget_ring.dart';
import 'package:travelmate/presentation/widgets/travel_nav_bar.dart';

void main() {
  const items = [
    TravelNavItem(
        icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
    TravelNavItem(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore,
        label: 'Explore'),
    TravelNavItem(icon: Icons.route, activeIcon: Icons.route, label: 'Plan'),
    TravelNavItem(
        icon: Icons.luggage_outlined,
        activeIcon: Icons.luggage,
        label: 'My Trips'),
    TravelNavItem(
        icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
  ];

  Widget buildBar(int current, ValueChanged<int> onTap) {
    return MaterialApp(
      home: Scaffold(
        bottomNavigationBar: TravelNavBar(
          items: items,
          currentIndex: current,
          onTap: onTap,
        ),
      ),
    );
  }

  testWidgets('TravelNavBar shows the label of the active tab only',
      (tester) async {
    await tester.pumpWidget(buildBar(0, (_) {}));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Explore'), findsNothing);
  });

  testWidgets('TravelNavBar reports the tapped tab index', (tester) async {
    int? tapped;
    await tester.pumpWidget(buildBar(0, (index) => tapped = index));

    await tester.tap(find.byIcon(Icons.explore_outlined));
    expect(tapped, 1);

    await tester.tap(find.byIcon(Icons.route));
    expect(tapped, 2);
  });

  testWidgets('BudgetRing shows the percentage used', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: BudgetRing(used: 50000, budget: 200000)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('25%'), findsOneWidget);
  });

  testWidgets('BudgetRing shows more than 100% when over budget',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: BudgetRing(used: 300, budget: 200)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('150%'), findsOneWidget);
  });

  testWidgets('TravelNavBar stays a normal bar height (not full screen)',
      (tester) async {
    await tester.pumpWidget(buildBar(2, (_) {}));
    final size = tester.getSize(find.byType(TravelNavBar));
    expect(size.height, lessThan(120));
  });
}
