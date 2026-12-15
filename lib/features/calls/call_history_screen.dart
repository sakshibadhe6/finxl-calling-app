import 'package:flutter/material.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  static const Color navy = Color(0xFF174477);

  final TextEditingController searchController = TextEditingController();

  final List<Map<String, String>> callHistory = [
    {
      'name': 'Rahul Sharma',
      'type': 'Audio',
      'status': 'Completed',
      'duration': '08:12',
      'date': '12 Dec 2026',
    },
    {
      'name': 'Priya Patel',
      'type': 'Video',
      'status': 'Missed',
      'duration': '00:00',
      'date': '11 Dec 2026',
    },
    {
      'name': 'Amit Verma',
      'type': 'Audio',
      'status': 'Completed',
      'duration': '12:44',
      'date': '10 Dec 2026',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filteredCalls = callHistory.where((call) {
      return call['name']!
          .toLowerCase()
          .contains(searchController.text.toLowerCase());
    }).toList();

    return Container(
      color: const Color(0xFFF3F6FA),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Call History',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search Student',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
          ),

          const SizedBox(height: 24),

          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Student')),
                    DataColumn(label: Text('Call Type')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Duration')),
                    DataColumn(label: Text('Date')),
                  ],
                  rows: filteredCalls.map((call) {
                    return DataRow(
                      cells: [
                        DataCell(Text(call['name']!)),
                        DataCell(Text(call['type']!)),
                        DataCell(Text(call['status']!)),
                        DataCell(Text(call['duration']!)),
                        DataCell(Text(call['date']!)),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}