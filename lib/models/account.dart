class Account {
  const Account({
    required this.id,
    required this.name,
    required this.startingPaise,
    this.styleKey = 'bank',
  });

  final String id;
  final String name;
  final int startingPaise;
  final String styleKey;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'startingPaise': startingPaise,
    'styleKey': styleKey,
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: (json['id'] ?? '').toString(),
    name: (json['name'] ?? 'Account').toString(),
    startingPaise: _toInt(json['startingPaise']),
    styleKey: (json['styleKey'] ?? 'bank').toString(),
  );

  Account copyWith({String? name, int? startingPaise, String? styleKey}) {
    return Account(
      id: id,
      name: name ?? this.name,
      startingPaise: startingPaise ?? this.startingPaise,
      styleKey: styleKey ?? this.styleKey,
    );
  }

  static int _toInt(Object? v) =>
      v is num ? v.round() : int.tryParse('$v') ?? 0;
}
