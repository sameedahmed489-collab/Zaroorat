import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../../database/firebase_service.dart';
import '../widgets/provider_card.dart';
import 'provider_detail_screen.dart';

class ResultsScreen extends StatefulWidget {
  final String query;
  final bool isUrdu;
  const ResultsScreen({super.key, required this.query, this.isUrdu = false});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = FirebaseService.searchProviders(widget.query);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.primary,
        title: Text(
          '"${widget.query}"',
          style: const TextStyle(color: AppColors.textOnDark),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textOnDark),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.accent));
          }
          if (snap.hasError) {
            return Center(
              child: Text(
                'Error: ${snap.error}',
                style: const TextStyle(color: AppColors.error),
              ),
            );
          }
          final results = snap.data ?? [];
          if (results.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 64, color: AppColors.textMuted),
                  const SizedBox(height: 16),
                  Text(
                    widget.isUrdu
                        ? '"${widget.query}" کے لیے کوئی نتیجہ نہیں'
                        : 'No results for "${widget.query}"',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 16),
                  ),
                ],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  widget.isUrdu
                      ? '${results.length} نتائج ملے'
                      : '${results.length} results found',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (_, i) => ProviderCard(
                    provider: results[i],
                    isUrdu: widget.isUrdu,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProviderDetailScreen(
                          provider: results[i],
                          isUrdu: widget.isUrdu,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
