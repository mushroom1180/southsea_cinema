import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUp(() async {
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

  test('Insert, read and number bookings', () async {
    expect(
      await CinemaDatabase.instance.getNextBookingNumber(),
      1001,
    );

    const Booking booking = Booking(
      bookingNumber: 1001,
      summary: '2 x F1 THE MOVIE (2025)',
      total: 15.00,
      date: '18/04/2026 12:45',
    );

    await CinemaDatabase.instance.insertBooking(booking);

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();

    expect(bookings.length, 1);
    expect(bookings.first.bookingNumber, 1001);
    expect(bookings.first.summary, '2 x F1 THE MOVIE (2025)');
    expect(bookings.first.total, 15.00);
    expect(bookings.first.date, '18/04/2026 12:45');

    expect(
      await CinemaDatabase.instance.getNextBookingNumber(),
      1002,
    );
  });

  test('Saves a booking and multiple items in one transaction', () async {
    const Booking booking = Booking(
      bookingNumber: 1001,
      summary: '2 x F1 THE MOVIE (2025), 1 x THE CONJURING (2013)',
      total: 21.50,
      date: '21/11/2026 12:30',
      items: <BookingItem>[
        BookingItem(
          movieId: 'f1',
          movieTitle: 'F1 THE MOVIE (2025)',
          unitPrice: 7.50,
          quantity: 2,
        ),
        BookingItem(
          movieId: 'conjuring',
          movieTitle: 'THE CONJURING (2013)',
          unitPrice: 6.50,
          quantity: 1,
        ),
      ],
    );

    final int bookingId = await CinemaDatabase.instance.insertBooking(booking);

    final Database db = await CinemaDatabase.instance.database;

    final List<Map<String, Object?>> bookingRows = await db.query('bookings');
    final List<Map<String, Object?>> itemRows = await db.query(
      'booking_items',
      orderBy: 'id',
    );

    expect(bookingRows.length, 1);
    expect(itemRows.length, 2);

    expect(itemRows[0]['booking_id'], bookingId);
    expect(itemRows[1]['booking_id'], bookingId);
    expect(itemRows[0]['movie_id'], 'f1');
    expect(itemRows[0]['movie_title'], 'F1 THE MOVIE (2025)');
    expect(itemRows[0]['unit_price'], 7.50);
    expect(itemRows[0]['quantity'], 2);
    expect(itemRows[1]['movie_id'], 'conjuring');
    expect(itemRows[1]['movie_title'], 'THE CONJURING (2013)');
    expect(itemRows[1]['unit_price'], 6.50);
    expect(itemRows[1]['quantity'], 1);

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();

    expect(bookings.length, 1);
    expect(bookings.first.items.length, 2);
    expect(bookings.first.items[0].movieId, 'f1');
    expect(bookings.first.items[0].movieTitle, 'F1 THE MOVIE (2025)');
    expect(bookings.first.items[0].unitPrice, 7.50);
    expect(bookings.first.items[0].quantity, 2);
    expect(bookings.first.items[1].movieId, 'conjuring');
    expect(bookings.first.items[1].movieTitle, 'THE CONJURING (2013)');
    expect(bookings.first.items[1].unitPrice, 6.50);
    expect(bookings.first.items[1].quantity, 1);
  });

  test('Rolls back the whole booking when an item insert fails', () async {
    const Booking booking = Booking(
      bookingNumber: 1001,
      summary: 'Invalid item booking',
      total: 7.50,
      date: '21/11/2026 12:30',
      items: <BookingItem>[
        BookingItem(
          movieId: 'f1',
          movieTitle: 'F1 THE MOVIE (2025)',
          unitPrice: 7.50,
          quantity: 1,
        ),
        BookingItem(
          movieId: 'invalid',
          movieTitle: 'Invalid Movie',
          unitPrice: 6.50,
          quantity: 0,
        ),
      ],
    );

    await expectLater(
      CinemaDatabase.instance.insertBooking(booking),
      throwsA(isA<DatabaseException>()),
    );

    final Database db = await CinemaDatabase.instance.database;
    final List<Map<String, Object?>> bookingRows = await db.query('bookings');
    final List<Map<String, Object?>> itemRows = await db.query('booking_items');

    expect(bookingRows, isEmpty);
    expect(itemRows, isEmpty);
  });

  test('Version 1 database upgrades without losing existing bookings',
      () async {
    await CinemaDatabase.instance.close();

    final String filePath = path.join(
      Directory.systemTemp.path,
      'cinema_migration_${DateTime.now().microsecondsSinceEpoch}.db',
    );

    final File file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }

    final Database versionOneDatabase =
        await databaseFactoryFfiNoIsolate.openDatabase(
      filePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: CinemaDatabase.instance.configureDatabase,
        onCreate: (Database db, int version) async {
          await db.execute('''
          CREATE TABLE bookings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            booking_number INTEGER NOT NULL,
            summary TEXT NOT NULL,
            total REAL NOT NULL,
            date TEXT NOT NULL
          )
          ''');
        },
      ),
    );

    await versionOneDatabase.insert(
      'bookings',
      <String, Object?>{
        'booking_number': 1001,
        'summary': '2 x F1 THE MOVIE (2025)',
        'total': 15.00,
        'date': '18/04/2026 12:45',
      },
    );

    await versionOneDatabase.close();

    final Database upgradedDatabase =
        await CinemaDatabase.instance.open(filePath);

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();

    expect(bookings.length, 1);
    expect(bookings.first.bookingNumber, 1001);
    expect(bookings.first.summary, '2 x F1 THE MOVIE (2025)');
    expect(bookings.first.total, 15.00);
    expect(bookings.first.date, '18/04/2026 12:45');

    final List<Map<String, Object?>> tableRows =
        await upgradedDatabase.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name = 'booking_items'",
    );

    expect(tableRows, isNotEmpty);

    await CinemaDatabase.instance.close();
    await file.delete();
  });
}
