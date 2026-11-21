import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  const BookingItem item = BookingItem(
    movieId: 'f1',
    movieTitle: 'F1 THE MOVIE (2025)',
    unitPrice: 7.50,
    quantity: 2,
  );

  test('lineTotal calculates the item total', () {
    expect(item.lineTotal, 15.00);
  });

  test('toMap converts the item for SQLite', () {
    expect(
      item.toMap(42),
      <String, Object?>{
        'booking_id': 42,
        'movie_id': 'f1',
        'movie_title': 'F1 THE MOVIE (2025)',
        'unit_price': 7.50,
        'quantity': 2,
      },
    );
  });

  test('fromMap restores a booking item', () {
    final BookingItem restored = BookingItem.fromMap(
      <String, Object?>{
        'booking_id': 42,
        'movie_id': 'f1',
        'movie_title': 'F1 THE MOVIE (2025)',
        'unit_price': 7.50,
        'quantity': 2,
      },
    );

    expect(restored.movieId, 'f1');
    expect(restored.movieTitle, 'F1 THE MOVIE (2025)');
    expect(restored.unitPrice, 7.50);
    expect(restored.quantity, 2);
  });

  test('whole-number SQLite price converts to double', () {
    final BookingItem restored = BookingItem.fromMap(
      <String, Object?>{
        'booking_id': 42,
        'movie_id': 'test-movie',
        'movie_title': 'Test Movie',
        'unit_price': 6,
        'quantity': 1,
      },
    );

    expect(restored.unitPrice, 6.0);
    expect(restored.unitPrice, isA<double>());
  });
}
