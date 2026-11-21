import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  const Booking booking = Booking(
    bookingNumber: 1004,
    summary: '2 x F1 THE MOVIE (2025)',
    total: 15.00,
    date: '01/01/2026 09:05',
  );

  test('New bookings omit database ids and convert to map', () {
    expect(booking.id, isNull);
    expect(booking.items, isEmpty);

    expect(
      booking.toMap(),
      <String, Object?>{
        'booking_number': 1004,
        'summary': '2 x F1 THE MOVIE (2025)',
        'total': 15.00,
        'date': '01/01/2026 09:05',
      },
    );
  });

  test('A database map converts back into a booking', () {
    final Map<String, Object?> row = <String, Object?>{
      'id': 7,
      'booking_number': 1010,
      'summary': '1 x THE CONJURING (2013)',
      'total': 6.50,
      'date': '02/01/2026 10:20',
    };

    final Booking restored = Booking.fromMap(row);

    expect(restored.id, 7);
    expect(restored.bookingNumber, 1010);
    expect(restored.summary, '1 x THE CONJURING (2013)');
    expect(restored.total, 6.50);
    expect(restored.date, '02/01/2026 10:20');
    expect(restored.items, isEmpty);

    expect(restored.toMap(), row);
  });

  test('fromMap preserves a supplied BookingItem list', () {
    const BookingItem item = BookingItem(
      movieId: 'f1',
      movieTitle: 'F1 THE MOVIE (2025)',
      unitPrice: 7.50,
      quantity: 2,
    );

    final Map<String, Object?> row = <String, Object?>{
      'id': 8,
      'booking_number': 1011,
      'summary': '2 x F1 THE MOVIE (2025)',
      'total': 15.00,
      'date': '03/01/2026 11:30',
    };

    final Booking restored = Booking.fromMap(
      row,
      items: const <BookingItem>[item],
    );

    expect(restored.items, isNotEmpty);
    expect(restored.items.length, 1);
    expect(restored.items.first.movieId, 'f1');
    expect(restored.items.first.movieTitle, 'F1 THE MOVIE (2025)');
  });

  test('Whole-number SQLite totals become doubles', () {
    final Map<String, Object?> row = booking.toMap();

    row['total'] = 6;

    final Booking restored = Booking.fromMap(row);

    expect(restored.total, 6.0);
    expect(restored.total, isA<double>());
  });
}
