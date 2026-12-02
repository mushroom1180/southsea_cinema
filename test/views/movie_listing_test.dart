import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/models/ticket_item.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/views/movie_listing.dart';

const Movie testMovie = Movie(
  id: 'f1',
  title: 'F1 THE MOVIE (2025)',
  ageRating: '12A',
  synopsis: 'Test synopsis',
  screeningTime: 'Saturday 26 Sep 2026, 18:00',
  imagePath: 'assets/images/f1.jpg',
  price: 7.50,
);

void main() {
  setUp(() {
    BasketRepository.instance.clear();
  });

  testWidgets('Zero quantity shows validation message',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MovieListing(movie: testMovie),
      ),
    );

    await tester.ensureVisible(find.text('Add to order'));
    await tester.tap(find.text('Add to order'));
    await tester.pump();

    expect(find.text('Please select at least 1 ticket'), findsOneWidget);
    expect(BasketRepository.instance.getItems(), isEmpty);
  });

  testWidgets('Selecting quantity 2 updates subtotal and adds it to the basket',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MovieListing(movie: testMovie),
      ),
    );

    final DropdownMenu<int> dropdown =
        tester.widget<DropdownMenu<int>>(find.byType(DropdownMenu<int>));

    dropdown.onSelected!(2);
    await tester.pump();

    expect(find.text('£15.00'), findsOneWidget);

    await tester.ensureVisible(find.text('Add to order'));
    await tester.tap(find.text('Add to order'));
    await tester.pump();

    expect(
      find.text('Added 2 ticket(s) to basket'),
      findsOneWidget,
    );

    final List<TicketItem> items = BasketRepository.instance.getItems();
    expect(items.length, 1);
    expect(items.first.movie.id, 'f1');
    expect(items.first.quantity, 2);
    expect(items.first.lineTotal, 15.00);
  });

  testWidgets('Wide layout displays ticket details in a row',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: MovieListing(movie: testMovie),
      ),
    );

    final Text title = tester.widget<Text>(
      find.text('F1 THE MOVIE (2025) (12A)'),
    );

    expect(title.style?.fontSize, 36);
    expect(find.text('Adult (£7.50)'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Row),
        matching: find.byType(DropdownMenu<int>),
      ),
      findsWidgets,
    );
  });
}
