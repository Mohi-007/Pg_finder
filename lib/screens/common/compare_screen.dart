import 'package:flutter/material.dart';
import '../../models/pg_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/smart_pg_image.dart';

class CompareScreen extends StatelessWidget {
  final List<PgModel> pgs;
  const CompareScreen({super.key, required this.pgs});

  @override
  Widget build(BuildContext context) {
    if (pgs.length < 2) {
      return Scaffold(
        appBar: AppBar(title: const Text('Compare PGs')),
        body: const Center(
          child: Text('Select at least 2 PGs to compare side by side.'),
        ),
      );
    }

    final lowestMinRent =
        pgs.map((p) => p.rentMin).reduce((a, b) => a < b ? a : b);

    return Scaffold(
      appBar: AppBar(title: Text('Compare ${pgs.length} PGs')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            dataRowMinHeight: 52,
            dataRowMaxHeight: 92,
            headingRowHeight: 112,
            columnSpacing: 20,
            columns: [
              const DataColumn(
                label: Text('Feature',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              ...pgs.map(
                (p) => DataColumn(
                  label: SizedBox(
                    width: 140,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SmartPgImage(
                            source: p.imageUrls.isNotEmpty
                                ? p.imageUrls.first
                                : null,
                            width: 110,
                            height: 54,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          p.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            rows: [
              _row(
                'Monthly Rent',
                pgs
                    .map((p) => p.rentMin == lowestMinRent
                        ? '${p.rentDisplay}\n(Best Price)'
                        : p.rentDisplay)
                    .toList(),
                highlightIdx: pgs.indexWhere((p) => p.rentMin == lowestMinRent),
              ),
              if (pgs.any((p) => p.matchScore != null))
                _row(
                  'Match Score',
                  pgs
                      .map((p) => p.matchScore != null
                          ? '${p.matchScore!.toStringAsFixed(0)}%'
                          : '-')
                      .toList(),
                ),
              _row('Gender', pgs.map((p) => p.genderCategory).toList()),
              _row('Food', pgs.map((p) => p.foodPreference).toList()),
              _row('AC', pgs.map((p) => p.hasAc ? 'Yes' : 'No').toList()),
              _row(
                  'Non-AC', pgs.map((p) => p.hasNonAc ? 'Yes' : 'No').toList()),
              _row('Sharing', pgs.map((p) => p.sharingTypes.join(', ')).toList()),
              _row('Address', pgs.map((p) => p.address).toList()),
              _row('Contact', pgs.map((p) => p.phone).toList()),
              _row(
                'Amenities',
                pgs
                    .map((p) => p.amenities.isEmpty
                        ? 'None listed'
                        : p.amenities.join(', '))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  DataRow _row(String label, List<String> values, {int? highlightIdx}) {
    return DataRow(
      cells: [
        DataCell(Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600))),
        ...values.asMap().entries.map(
          (entry) {
            final isHighlighted = highlightIdx == entry.key;
            return DataCell(
              SizedBox(
                width: 140,
                child: Text(
                  entry.value,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        isHighlighted ? FontWeight.bold : FontWeight.normal,
                    color: isHighlighted ? AppTheme.success : null,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
