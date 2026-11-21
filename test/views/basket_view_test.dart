import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/models/ticket_item.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const Movie testMovie = Movie(
  id: 'movie-1',
  title: 'Test Movie',
  ageRating: '12A',
  synopsis: 'Test synopsis',
  screeningTime: '18:00',
  imagePath: 'assets/images/test.jpg',
  price: 6.00,
);

const Movie testMovie2 = Movie(
  id: 'movie-2',
  title: 'Test Movie 2',
  ageRating: '15',
  synopsis: 'Test synopsis 2',
  screeningTime: '19:00',
  imagePath: 'assets/images/test2.jpg',
  price: 7.00,
);

const Movie testMovie3 = Movie(
  id: 'movie-3',
  title: 'Test Movie 3',
  ageRating: 'PG',
  synopsis: 'Test synopsis 3',
  screeningTime: '20:00',
  imagePath: 'assets/images/test3.jpg',
  price: 8.00,
);
void main() {
  setUp(() async {
    BasketRepository.instance.clear();

    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;

    final Database database = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: CinemaDatabase.instance.configureDatabase,
        onCreate: CinemaDatabase.instance.createTables,
        onUpgrade: CinemaDatabase.instance.upgradeDatabase,
      ),
    );

    CinemaDatabase.instance.setDatabase(database);
  });

  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  testWidgets(
    'BasketView displays empty message when basket has no items',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Your basket is empty'),
        findsOneWidget,
      );

      expect(
        find.text('BUY TICKETS'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'BasketView renders items and removes item when delete pressed',
    (WidgetTester tester) async {
      const TicketItem item = TicketItem(
        movie: testMovie,
        quantity: 2,
      );

      BasketRepository.instance.addItem(item);

      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Your basket'),
        findsOneWidget,
      );

      expect(
        find.text('2 x Test Movie'),
        findsOneWidget,
      );

      expect(
        find.text('£12.00'),
        findsWidgets,
      );

      expect(
        find.text('BUY TICKETS'),
        findsOneWidget,
      );

      await tester.tap(
        find.byIcon(Icons.delete_outline),
      );

      await tester.pump();

      expect(
        find.text('Your basket is empty'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Checkout saves the booking and clears the basket',
    (WidgetTester tester) async {
      BasketRepository.instance.addItem(
        const TicketItem(
          movie: testMovie,
          quantity: 2,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.runAsync(() async {
        await tester.tap(
          find.text('BUY TICKETS'),
        );

        await tester.pumpAndSettle();
      });

      await tester.pumpAndSettle();

      final List<Booking>? bookings = await tester.runAsync(() async {
        return await CinemaDatabase.instance.getAllBookings();
      });

      expect(bookings, isNotNull);

      if (bookings != null) {
        expect(bookings.length, 1);
        expect(bookings[0].bookingNumber, 1001);
        expect(
          bookings[0].summary,
          '2 x Test Movie',
        );
        expect(bookings[0].total, 12.00);
        expect(bookings[0].items.length, 1);
        expect(bookings[0].items.first.movieId, 'movie-1');
        expect(bookings[0].items.first.movieTitle, 'Test Movie');
        expect(bookings[0].items.first.unitPrice, 6.00);
        expect(bookings[0].items.first.quantity, 2);
      }

      expect(
        BasketRepository.instance.getItems(),
        isEmpty,
      );

      expect(
        find.text('Booking 1001 saved'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Checkout keeps the basket when saving fails',
    (WidgetTester tester) async {
      BasketRepository.instance.addItem(
        const TicketItem(
          movie: testMovie,
          quantity: 2,
        ),
      );
      BasketRepository.instance.addItem(
        const TicketItem(
          movie: testMovie2,
          quantity: 0,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.runAsync(() async {
        await tester.tap(
          find.text('BUY TICKETS'),
        );

        await tester.pumpAndSettle();
      });

      await tester.pumpAndSettle();

      expect(
        BasketRepository.instance.getItems().length,
        2,
      );

      expect(
        find.text('2 x Test Movie'),
        findsOneWidget,
      );

      expect(
        find.text('0 x Test Movie 2'),
        findsOneWidget,
      );

      expect(
        find.textContaining(
          'Could not save your booking',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'BasketView lists saved bookings newest first',
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        await CinemaDatabase.instance.insertBooking(
          const Booking(
            bookingNumber: 1001,
            summary: '1 x Test Movie',
            total: 6.00,
            date: '01/01/2026 10:00',
          ),
        );

        await CinemaDatabase.instance.insertBooking(
          const Booking(
            bookingNumber: 1002,
            summary: '2 x Test Movie',
            total: 12.00,
            date: '02/01/2026 11:00',
            items: <BookingItem>[
              BookingItem(
                movieId: 'movie-1',
                movieTitle: 'Test Movie',
                unitPrice: 6.00,
                quantity: 2,
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: BasketView(),
          ),
        );

        await tester.pumpAndSettle();
      });

      await tester.pump();

      expect(
        find.text('Booking #1002'),
        findsOneWidget,
      );

      expect(
        find.text('Booking #1001'),
        findsOneWidget,
      );

      expect(
        find.text('1 x Test Movie'),
        findsOneWidget,
      );

      expect(
        find.text('2 x Test Movie — £6.00 each, £12.00'),
        findsOneWidget,
      );

      final double newestY = tester
          .getTopLeft(
            find.text('Booking #1002'),
          )
          .dy;

      final double oldestY = tester
          .getTopLeft(
            find.text('Booking #1001'),
          )
          .dy;

      expect(
        newestY,
        lessThan(oldestY),
      );
    },
  );

  testWidgets(
    'BasketView shows an empty state when there are no bookings',
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          const MaterialApp(
            home: BasketView(),
          ),
        );

        await tester.pumpAndSettle();
      });

      await tester.pump();

      expect(
        find.text('No bookings yet'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'BasketView removes the middle film using a key',
    (WidgetTester tester) async {
      BasketRepository.instance.addItem(
        const TicketItem(
          movie: testMovie,
          quantity: 1,
        ),
      );

      BasketRepository.instance.addItem(
        const TicketItem(
          movie: testMovie2,
          quantity: 1,
        ),
      );

      BasketRepository.instance.addItem(
        const TicketItem(
          movie: testMovie3,
          quantity: 1,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('1 x Test Movie 2'),
        findsOneWidget,
      );

      expect(
        find.text('1 x Test Movie 3'),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(
          const Key('delete_1'),
        ),
      );

      await tester.pump();
    },
  );

  testWidgets(
    'Checkout saves multiple booking items and clears the basket',
    (WidgetTester tester) async {
      BasketRepository.instance.addItem(
        const TicketItem(movie: testMovie, quantity: 2),
      );
      BasketRepository.instance.addItem(
        const TicketItem(movie: testMovie2, quantity: 1),
      );

      await tester.pumpWidget(
        const MaterialApp(home: BasketView()),
      );

      await tester.runAsync(() async {
        await tester.tap(find.text('BUY TICKETS'));
        await tester.pumpAndSettle();
      });

      await tester.pumpAndSettle();

      final List<Booking>? bookings = await tester.runAsync(() async {
        return await CinemaDatabase.instance.getAllBookings();
      });

      expect(bookings, isNotNull);
      if (bookings != null) {
        expect(bookings.length, 1);
        expect(bookings.first.items.length, 2);
        expect(bookings.first.items[0].movieId, 'movie-1');
        expect(bookings.first.items[0].quantity, 2);
        expect(bookings.first.items[1].movieId, 'movie-2');
        expect(bookings.first.items[1].quantity, 1);
      }

      expect(BasketRepository.instance.getItems(), isEmpty);
      expect(find.text('Booking 1001 saved'), findsOneWidget);
    },
  );
}
