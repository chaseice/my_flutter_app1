import 'package:string_similarity/string_similarity.dart';
import '../models/question.dart';

class MatchResult {
  final Question question;
  final double score;

  MatchResult(this.question, this.score);
}

class MatcherService {
  final List<Question> questions;

  MatcherService(this.questions);

  String _cleanText(String text) {
    if (text.isEmpty) return "";
    // 移除非字母、数字和中文的标点空白符
    return text.replaceAll(RegExp(r'[^\w\u4e00-\u9fa5]'), '').toLowerCase();
  }

  List<MatchResult> findBestMatch(String ocrText, {int topN = 3}) {
    if (questions.isEmpty || ocrText.isEmpty) return [];

    String cleanedOcr = _cleanText(ocrText);
    if (cleanedOcr.isEmpty) return [];

    List<MatchResult> results = [];

    for (var q in questions) {
      String qText = _cleanText(q.question);
      if (qText.isEmpty) continue;

      // 使用 diceSørensen 系数计算相似度 (返回 0.0 到 1.0)
      double score = qText.similarityTo(cleanedOcr);
      
      // 容错：如果 OCR 文本完全包含了题目文本，也给个高分
      if (cleanedOcr.contains(qText)) {
        score = score < 0.8 ? 0.8 : score;
      } else if (qText.contains(cleanedOcr)) {
        score = score < 0.7 ? 0.7 : score;
      }

      results.add(MatchResult(q, score * 100)); // 转为百分制
    }

    // 按得分降序排序
    results.sort((a, b) => b.score.compareTo(a.score));

    return results.take(topN).toList();
  }
}
