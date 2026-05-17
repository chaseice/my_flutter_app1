class Question {
  final String type;
  final String question;
  final Map<String, String> options;
  final List<String> answerKeys;
  final List<String> answerText;

  Question({
    required this.type,
    required this.question,
    required this.options,
    required this.answerKeys,
    required this.answerText,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      type: json['type'] ?? '未知',
      question: json['question'] ?? '',
      options: Map<String, String>.from(json['options'] ?? {}),
      answerKeys: List<String>.from(json['answerKeys'] ?? []),
      answerText: List<String>.from(json['answerText'] ?? []),
    );
  }
}
