import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pg_finder/models/pg_model.dart';
import 'package:pg_finder/screens/auth/register_role_screen.dart';
import 'package:pg_finder/screens/common/compare_screen.dart';
import 'package:pg_finder/services/quote_service.dart';
import 'package:pg_finder/services/seed_data.dart';
import 'package:pg_finder/services/pg_service.dart';
import 'package:pg_finder/utils/match_score.dart';
import 'package:pg_finder/utils/featured_pg.dart';
import 'package:pg_finder/utils/auth_error_message.dart';
import 'package:pg_finder/utils/validators.dart';
import 'package:pg_finder/widgets/pg_card.dart';

void main() {
  group('Validators', () {
    test('validates 10-digit phone numbers', () {
      expect(Validators.phone('9876543210'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone(''), isNotNull);
    });

    group('Auth error messages', () {
      test('explains how to enable Firebase email/password authentication', () {
        final error = FirebaseAuthException(
          code: 'unknown',
          message:
              '[firebase_auth/unknown] An internal error has occurred. [ CONFIGURATION_NOT_FOUND ]',
        );

        expect(
          authErrorMessage(error),
          contains('enable Email/Password'),
        );
      });
    });

    test('validates email and password', () {
      expect(Validators.email('user@pgfinder.demo'), isNull);
      expect(Validators.email('invalid-email'), isNotNull);
      expect(Validators.password('123456'), isNull);
      expect(Validators.password('123'), isNotNull);
    });
  });

  group('MatchScoreCalculator', () {
    test('ranks exact-match PG higher than mismatched PG', () {
      final user = SeedData.demoUser();
      final pgs = SeedData.samplePgs();
      final ranked = MatchScoreCalculator.rankByMatchScore(pgs, user);

      expect(ranked.length, pgs.length);
      expect(ranked.first.matchScore, isNotNull);
      expect(ranked.first.matchScore!, greaterThan(ranked.last.matchScore!));
      // Demo user is Male preferring AC, Both food, Single/Double, 7k-13k -> pg_001 is Boys AC/Non-AC Both 8.5k-14.5k
      expect(ranked.first.id, 'pg_001');
    });

    group('Location search', () {
      test('resolves Bengaluru quick locations without platform geocoding',
          () async {
        final service = PgService();

        final koramangala = await service.resolveLocationQuery('Koramangala');
        final indiranagar = await service.resolveLocationQuery('Indiranagar');

        expect(koramangala?.latitude, closeTo(12.9352, 0.0001));
        expect(koramangala?.longitude, closeTo(77.6245, 0.0001));
        expect(indiranagar?.latitude, closeTo(12.9784, 0.0001));
        expect(indiranagar?.longitude, closeTo(77.6408, 0.0001));
      });
    });

    test('scores co-ed lower than exact gender match', () {
      final user = SeedData.demoUser();
      final boysPg = SeedData.samplePgs().first;
      final coedPg = PgModel(
        id: 'coed',
        ownerUid: boysPg.ownerUid,
        name: boysPg.name,
        phone: boysPg.phone,
        email: boysPg.email,
        address: boysPg.address,
        latitude: boysPg.latitude,
        longitude: boysPg.longitude,
        rentMin: boysPg.rentMin,
        rentMax: boysPg.rentMax,
        genderCategory: 'Co-ed',
        sharingTypes: boysPg.sharingTypes,
        hasAc: boysPg.hasAc,
        hasNonAc: boysPg.hasNonAc,
        foodPreference: boysPg.foodPreference,
        amenities: boysPg.amenities,
        imageUrls: boysPg.imageUrls,
        createdAt: boysPg.createdAt,
        updatedAt: boysPg.updatedAt,
      );
      expect(
        MatchScoreCalculator.calculate(boysPg, user),
        greaterThan(MatchScoreCalculator.calculate(coedPg, user)),
      );
    });
  });

  group('QuoteService', () {
    testWidgets('loads quotes.json and returns date-specific quote',
        (tester) async {
      final service = QuoteService();
      await service.load();
      final dec8 = service.getTodayQuote(DateTime(2026, 12, 8));
      expect(dec8.author, 'PG Finder');
      final anyDay = service.getTodayQuote(DateTime(2026, 6, 15));
      expect(anyDay.quote.isNotEmpty, isTrue);
    });

    group('FeaturedPg', () {
      test('selects the same weekly PG independent of input order', () {
        final pgs = SeedData.samplePgs();
        final date = DateTime(2026, 12, 8);

        expect(
          FeaturedPg.forWeek(pgs, date)!.id,
          FeaturedPg.forWeek(pgs.reversed.toList(), date)!.id,
        );
        expect(FeaturedPg.forWeek([], date), isNull);
      });
    });
  });

  group('UI Widgets & Screens', () {
    testWidgets('PgCard renders PG details, match score and actions',
        (tester) async {
      final pg = SeedData.samplePgs().first.copyWith(matchScore: 92);
      var favTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PgCard(
                pg: pg,
                showMatchScore: true,
                showCompare: true,
                onFavourite: () => favTapped = true,
              ),
            ),
          ),
        ),
      );
      expect(find.text(pg.name), findsOneWidget);
      expect(find.text('92% Match'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.favorite_border));
      expect(favTapped, isTrue);
    });

    testWidgets('RegisterRoleScreen displays User and PG Owner role cards',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RegisterRoleScreen()));
      expect(find.text('Looking for a PG'), findsOneWidget);
      expect(find.text('PG Owner'), findsOneWidget);
    });

    testWidgets('CompareScreen renders side-by-side comparison table',
        (tester) async {
      final pgs = SeedData.samplePgs().take(2).toList();
      await tester.pumpWidget(MaterialApp(home: CompareScreen(pgs: pgs)));
      expect(find.text('Compare 2 PGs'), findsOneWidget);
      expect(find.text(pgs[0].name), findsOneWidget);
      expect(find.text(pgs[1].name), findsOneWidget);
    });
  });
}
