class ZoneWard {
  const ZoneWard({
    required this.id,
    required this.code,
    required this.name,
    required this.localGovernmentArea,
    this.priorityWeight = 1.0,
    this.scheduledDays = const <int>[],
  });

  final String id;
  final String code;
  final String name;
  final String localGovernmentArea;
  final double priorityWeight;
  final List<int> scheduledDays;

  ZoneWard copyWith({
    String? id,
    String? code,
    String? name,
    String? localGovernmentArea,
    double? priorityWeight,
    List<int>? scheduledDays,
  }) => ZoneWard(
        id: id ?? this.id,
        code: code ?? this.code,
        name: name ?? this.name,
        localGovernmentArea: localGovernmentArea ?? this.localGovernmentArea,
        priorityWeight: priorityWeight ?? this.priorityWeight,
        scheduledDays: scheduledDays ?? this.scheduledDays,
      );
}