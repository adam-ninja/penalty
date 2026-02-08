class Penalty {
  final String id;
  final String text;
  final String? genderRestriction;

  Penalty({required this.id, required this.text, this.genderRestriction});

  Map<String, dynamic> toMap() {
    return {'id': id, 'text': text, 'gender_restriction': genderRestriction};
  }

  factory Penalty.fromMap(Map<String, dynamic> m) {
    return Penalty(
      id: m['id'].toString(),
      text: m['text'].toString(),
      genderRestriction: m['gender_restriction'] as String?,
    );
  }
}
