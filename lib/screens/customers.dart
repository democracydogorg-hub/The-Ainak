import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../theme.dart';

/// Customer book, built automatically from bills that carry a name/phone.
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  List<Map<String, dynamic>> _rows = [];
  final _search = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await Repo.customers(search: _search.text); // scoped in Repo
    if (mounted)
      setState(() {
        _rows = rows;
        _loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => _load(),
              decoration: const InputDecoration(
                hintText: 'Search by name or phone',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No customers yet.\nAdd a name and phone while billing — they are saved here automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AinakColors.muted, height: 1.5),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: _rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final c = _rows[i];
                      final due = (c['due'] as num).toDouble();
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AinakColors.brand.withValues(
                              alpha: 0.15,
                            ),
                            child: Text(
                              '${c['name']}'.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                color: AinakColors.brand,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(
                            '${c['name']}',
                            style: const TextStyle(fontSize: 13.5),
                          ),
                          subtitle: Text(
                            '${(c['phone'] ?? '').toString().isEmpty ? 'No phone' : c['phone']} · ${c['bills']} bills',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AinakColors.muted,
                            ),
                          ),
                          trailing: due > 0.005
                              ? Text(
                                  'Due ${Money.inr(due, decimals: false)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AinakColors.red,
                                  ),
                                )
                              : const Icon(
                                  Icons.chevron_right,
                                  color: AinakColors.muted,
                                ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
