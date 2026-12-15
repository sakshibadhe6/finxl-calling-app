import 'package:flutter/material.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  static const Color navy = Color(0xFF174477);

  final TextEditingController searchController = TextEditingController();

  final List<Map<String, String>> students = [
    {
      'name': 'Rahul Sharma',
      'phone': '+91 9876543210',
      'course': 'Data Analytics',
      'status': 'Available',
    },
    {
      'name': 'Priya Patel',
      'phone': '+91 9876543211',
      'course': 'Python Development',
      'status': 'Available',
    },
    {
      'name': 'Amit Verma',
      'phone': '+91 9876543212',
      'course': 'Java Development',
      'status': 'Busy',
    },
  ];

  Map<String, String>? selectedStudent;
  String callStatus = 'No active call';
  String callType = '';

  List<Map<String, String>> get filteredStudents {
    final query = searchController.text.toLowerCase();

    return students.where((student) {
      return student['name']!.toLowerCase().contains(query) ||
          student['phone']!.contains(query);
    }).toList();
  }

  void startCall(String type) {
    if (selectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a student first.'),
        ),
      );
      return;
    }

    setState(() {
      callType = type;
      callStatus = '$type call ready for ${selectedStudent!['name']}';
    });
  }

  void endCall() {
    setState(() {
      callStatus = 'Call ended';
      callType = '';
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F6FA),
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Calling Centre',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Search and select a student to initiate a call.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 25),

          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _buildStudentList(),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: _buildCallPanel(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentList() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Student',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 18),

          TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search name or phone number',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),

          const SizedBox(height: 15),

          Expanded(
            child: ListView(
              children: filteredStudents.map((student) {
                final isSelected = selectedStudent == student;

                return Card(
                  elevation: 0,
                  color: isSelected
                      ? const Color(0xFFEAF1F9)
                      : Colors.white,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF1F9),
                      child: Icon(Icons.person, color: navy),
                    ),
                    title: Text(
                      student['name']!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${student['phone']}\n${student['course']}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      student['status']!,
                      style: TextStyle(
                        fontSize: 11,
                        color: student['status'] == 'Available'
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        selectedStudent = student;
                        callStatus = 'Student selected';
                        callType = '';
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Call Panel',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 28),

          Center(
            child: CircleAvatar(
              radius: 42,
              backgroundColor: const Color(0xFFEAF1F9),
              child: Icon(
                selectedStudent == null ? Icons.person : Icons.person_outline,
                size: 45,
                color: navy,
              ),
            ),
          ),

          const SizedBox(height: 15),

          Center(
            child: Text(
              selectedStudent?['name'] ?? 'No Student Selected',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
          ),

          const SizedBox(height: 6),

          Center(
            child: Text(
              selectedStudent?['phone'] ?? 'Select a student to continue',
              style: const TextStyle(color: Colors.grey),
            ),
          ),

          const SizedBox(height: 25),
          const Divider(),
          const SizedBox(height: 15),

          const Text(
            'Call Status',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6FA),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              callStatus,
              style: const TextStyle(color: navy),
            ),
          ),

          const Spacer(),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: selectedStudent == null
                  ? null
                  : () => startCall('Audio'),
              icon: const Icon(Icons.call),
              label: const Text('Audio Call'),
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(15),
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: selectedStudent == null
                  ? null
                  : () => startCall('Video'),
              icon: const Icon(Icons.videocam),
              label: const Text('Video Call'),
              style: OutlinedButton.styleFrom(
                foregroundColor: navy,
                padding: const EdgeInsets.all(15),
              ),
            ),
          ),

          const SizedBox(height: 12),

          if (callType.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: endCall,
                icon: const Icon(Icons.call_end),
                label: const Text('End Call'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(15),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
