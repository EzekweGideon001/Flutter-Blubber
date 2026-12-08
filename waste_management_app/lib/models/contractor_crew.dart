enum CrewAvailability { operational, delayed, breakdown, offline }

class ContractorCrew {
  const ContractorCrew({
    required this.id,
    required this.name,
    required this.assignedWardIds,
    this.maxCapacity = 10,
    this.activeWorkload = 0,
    this.isActive = true,
    this.availability = CrewAvailability.operational,
  });

  final String id;
  final String name;
  final List<String> assignedWardIds;
  final int maxCapacity;
  final int activeWorkload;
  final bool isActive;
  final CrewAvailability availability;

  bool get canAcceptTask =>
      isActive &&
      availability != CrewAvailability.breakdown &&
      availability != CrewAvailability.offline &&
      activeWorkload < maxCapacity;

  ContractorCrew copyWith({
    String? id,
    String? name,
    List<String>? assignedWardIds,
    int? maxCapacity,
    int? activeWorkload,
    bool? isActive,
    CrewAvailability? availability,
  }) =>
      ContractorCrew(
        id: id ?? this.id,
        name: name ?? this.name,
        assignedWardIds: assignedWardIds ?? this.assignedWardIds,
        maxCapacity: maxCapacity ?? this.maxCapacity,
        activeWorkload: activeWorkload ?? this.activeWorkload,
        isActive: isActive ?? this.isActive,
        availability: availability ?? this.availability,
      );
}