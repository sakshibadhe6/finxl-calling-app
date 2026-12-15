class CallModel {
  final String id;
  final String contactName;
  final String status;
  final String type;
  final String duration;
  final DateTime dateTime;

  const CallModel({
    required this.id,
    required this.contactName,
    required this.status,
    required this.type,
    required this.duration,
    required this.dateTime,
  });
}