class City {
  final String id;
  final String name;
  final String state;
  final bool active;
  final String? createdAt;

  City({
    required this.id,
    required this.name,
    required this.state,
    this.active = true,
    this.createdAt,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      active: json['active'] as bool? ?? true,
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'state': state,
      'active': active,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }
}
