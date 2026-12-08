import '../models/pg_model.dart';
import '../models/user_model.dart';

/// PG Match Score ranks listings based on user's preferences.
/// Score ranges from 0 to 100.
class MatchScoreCalculator {
  static double calculate(PgModel pg, UserModel user) {
    double score = 0;
    const double totalWeight = 100.0;

    // Rent budget (weight 30)
    const rentWeight = 30.0;
    if (user.rentBudgetMin != null && user.rentBudgetMax != null) {
      final mid = (pg.rentMin + pg.rentMax) / 2;
      if (mid >= user.rentBudgetMin! && mid <= user.rentBudgetMax!) {
        score += rentWeight;
      } else if (mid < user.rentBudgetMin! && user.rentBudgetMin! > 0) {
        final diff = user.rentBudgetMin! - mid;
        final ratio = 1 - (diff / (user.rentBudgetMin! * 0.5)).clamp(0.0, 1.0);
        score += rentWeight * ratio;
      } else if (user.rentBudgetMax! > 0) {
        final diff = mid - user.rentBudgetMax!;
        final ratio = 1 - (diff / (user.rentBudgetMax! * 0.5)).clamp(0.0, 1.0);
        score += rentWeight * ratio;
      }
    } else {
      score += rentWeight * 0.5;
    }

    // Gender category (weight 25)
    const genderWeight = 25.0;
    final prefGender = (user.preferredGender ?? user.gender).trim().toLowerCase();
    final pgGender = pg.genderCategory.trim().toLowerCase();
    if (prefGender.isNotEmpty) {
      final isExact = (prefGender == 'male' && pgGender == 'boys') ||
          (prefGender == 'female' && pgGender == 'girls') ||
          prefGender == pgGender;
      if (isExact) {
        score += genderWeight;
      } else if (pgGender == 'co-ed') {
        score += genderWeight * 0.8;
      }
    } else {
      score += genderWeight * 0.6;
    }

    // Food (weight 15)
    const foodWeight = 15.0;
    if (user.preferredFood != null && user.preferredFood!.isNotEmpty) {
      final pref = user.preferredFood!.toLowerCase();
      final pgFood = pg.foodPreference.toLowerCase();
      if (pgFood == pref || pgFood == 'both') {
        score += foodWeight;
      } else if (pref == 'both' && pgFood != 'none') {
        score += foodWeight * 0.8;
      }
    } else {
      score += foodWeight * 0.5;
    }

    // AC preference (weight 15)
    const acWeight = 15.0;
    if (user.preferredAc != null) {
      if (user.preferredAc! && pg.hasAc) {
        score += acWeight;
      } else if (!user.preferredAc! && pg.hasNonAc) {
        score += acWeight;
      } else if (pg.hasAc || pg.hasNonAc) {
        score += acWeight * 0.3;
      }
    } else {
      score += acWeight * 0.5;
    }

    // Sharing types (weight 15)
    const sharingWeight = 15.0;
    if (user.preferredSharing != null && user.preferredSharing!.isNotEmpty) {
      final matches = user.preferredSharing!
          .where((s) => pg.sharingTypes.contains(s))
          .length;
      if (matches > 0) {
        score += sharingWeight * (matches / user.preferredSharing!.length);
      }
    } else {
      score += sharingWeight * 0.5;
    }

    return (score / totalWeight * 100).clamp(0, 100);
  }

  static List<PgModel> rankByMatchScore(List<PgModel> pgs, UserModel user) {
    final scored = pgs.map((pg) {
      final score = calculate(pg, user);
      return pg.copyWith(matchScore: score);
    }).toList();
    scored.sort((a, b) => (b.matchScore ?? 0).compareTo(a.matchScore ?? 0));
    return scored;
  }
}
