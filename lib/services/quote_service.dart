import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

class Quote {
  final String quote;
  final String author;
  Quote({required this.quote, required this.author});
}

class QuoteService {
  static final QuoteService _instance = QuoteService._internal();
  factory QuoteService() => _instance;
  QuoteService._internal();

  List<Map<String, dynamic>>? _quotes;

  Future<void> load() async {
    if (_quotes != null) return;
    final raw = await rootBundle.loadString('assets/quotes.json');
    _quotes = List<Map<String, dynamic>>.from(jsonDecode(raw));
  }

  Quote getTodayQuote([DateTime? date]) {
    final target = date ?? DateTime.now();
    if (_quotes == null || _quotes!.isEmpty) {
      return Quote(
        quote: 'Every day is a fresh start. Make it count.',
        author: 'PG Finder',
      );
    }

    final key = DateFormat('MM-dd').format(target);
    for (final item in _quotes!) {
      if (item['date'] == key) {
        return Quote(
          quote: item['quote'] as String,
          author: item['author'] as String,
        );
      }
    }

    // Deterministically pick one quote per date for every day of the year.
    final dayOfYear = int.parse(DateFormat('D').format(target));
    final chosen = _quotes![dayOfYear % _quotes!.length];
    return Quote(
      quote: chosen['quote'] as String,
      author: chosen['author'] as String,
    );
  }

  Future<void> syncHomeWidget(Quote quote) async {
    try {
      await HomeWidget.saveWidgetData<String>('quote_text', quote.quote);
      await HomeWidget.saveWidgetData<String>('quote_author', quote.author);
      await HomeWidget.updateWidget(
        androidName: 'PgQuoteWidgetProvider',
      );
    } catch (e) {
      debugPrint('HomeWidget sync skipped: $e');
    }
  }
}
