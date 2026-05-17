import 'dart:io';
import 'package:excel/excel.dart';
import '../models/question.dart';

class ExcelParserService {
  Future<List<Question>> parseExcel(String filePath) async {
    try {
      var bytes = File(filePath).readAsBytesSync();
      var excel = Excel.decodeBytes(bytes);
      List<Question> questions = [];

      for (var table in excel.tables.keys) {
        var sheet = excel.tables[table];
        if (sheet == null || sheet.maxRows == 0) continue;

        // 获取表头
        var headerRow = sheet.row(0);
        List<String> headers = headerRow.map((cell) => cell?.value?.toString().trim() ?? '').toList();

        int typeCol = _findColumn(headers, ["题型", "类型"]);
        int questionCol = _findColumn(headers, ["题目", "题干", "内容", "问题", "标题"]);
        int answerCol = _findColumn(headers, ["答案", "正确答案"]);

        Map<String, int> optionCols = {};
        for (int i = 0; i < headers.length; i++) {
          String h = headers[i].toUpperCase();
          if (["A", "B", "C", "D", "E", "F", "G", "H"].contains(h)) {
            optionCols[h] = i;
          }
        }

        if (questionCol == -1 || answerCol == -1) {
          throw Exception("Excel中未找到'题目'和'答案'列");
        }

        for (int i = 1; i < sheet.maxRows; i++) {
          var row = sheet.row(i);
          if (row.isEmpty) continue;

          String qType = typeCol != -1 ? (row[typeCol]?.value?.toString().trim() ?? '未知') : '未知';
          String qText = row[questionCol]?.value?.toString().trim() ?? '';
          String ansRaw = row[answerCol]?.value?.toString().trim().toUpperCase() ?? '';

          if (qText.isEmpty) continue;

          Map<String, String> options = {};
          if (optionCols.isNotEmpty) {
            optionCols.forEach((key, colIndex) {
              if (colIndex < row.length) {
                String optVal = row[colIndex]?.value?.toString().trim() ?? '';
                if (optVal.isNotEmpty) {
                  options[key] = optVal;
                }
              }
            });
          }

          List<String> answerKeys = _parseAnswerKeys(ansRaw);
          List<String> answerText = [];

          if (qType.contains("判断") || ["对", "错", "正确", "错误", "T", "F", "√", "×"].contains(ansRaw)) {
            if (["对", "正确", "T", "√", "A"].contains(ansRaw)) {
              answerText = ["正确"];
              answerKeys = ["正确"];
            } else if (["错", "错误", "F", "×", "B"].contains(ansRaw)) {
              answerText = ["错误"];
              answerKeys = ["错误"];
            }
          } else {
            for (var key in answerKeys) {
              if (options.containsKey(key)) {
                answerText.add(options[key]!);
              } else {
                answerText.add(key);
              }
            }
          }

          questions.add(Question(
            type: qType,
            question: qText,
            options: options,
            answerKeys: answerKeys,
            answerText: answerText,
          ));
        }
      }
      return questions;
    } catch (e) {
      throw Exception("解析Excel失败: $e");
    }
  }

  int _findColumn(List<String> headers, List<String> keywords) {
    for (int i = 0; i < headers.length; i++) {
      for (var kw in keywords) {
        if (headers[i].contains(kw)) {
          return i;
        }
      }
    }
    return -1;
  }

  List<String> _parseAnswerKeys(String ansRaw) {
    List<String> keys = [];
    for (int i = 0; i < ansRaw.length; i++) {
      String char = ansRaw[i].toUpperCase();
      if ("ABCDEFGH".contains(char)) {
        keys.add(char);
      }
    }
    if (keys.isEmpty && ansRaw.isNotEmpty) {
      return [ansRaw];
    }
    return keys;
  }
}
