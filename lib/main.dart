import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import 'models/question.dart';
import 'services/excel_parser.dart';
import 'services/ocr_service.dart';
import 'services/matcher_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '拍照搜题助手',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ExcelParserService _excelParser = ExcelParserService();
  final OcrService _ocrService = OcrService();
  final ImagePicker _imagePicker = ImagePicker();
  
  MatcherService? _matcherService;
  
  String _statusMessage = "状态: 请先加载Excel题库";
  File? _imageFile;
  String _ocrText = "";
  List<MatchResult> _matchResults = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }

  Future<void> _loadExcel() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _isLoading = true;
          _statusMessage = "状态: 正在解析题库...";
        });

        String path = result.files.single.path!;
        List<Question> questions = await _excelParser.parseExcel(path);
        _matcherService = MatcherService(questions);

        setState(() {
          _isLoading = false;
          _statusMessage = "状态: 题库加载成功，共 ${questions.length} 题";
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = "状态: 题库加载失败";
      });
      _showErrorDialog("解析Excel失败: $e");
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
          _ocrText = "";
          _matchResults = [];
        });
      }
    } catch (e) {
      _showErrorDialog("获取图片失败: $e");
    }
  }

  Future<void> _searchQuestion() async {
    if (_matcherService == null) {
      _showErrorDialog("请先加载Excel题库！");
      return;
    }

    if (_imageFile == null && _ocrText.isEmpty) {
      _showErrorDialog("请先拍照或选择图片！");
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = "状态: 正在进行OCR识别...";
    });

    try {
      String textToSearch = _ocrText;
      
      // 如果有图片且还未OCR识别
      if (_imageFile != null && _ocrText.isEmpty) {
        textToSearch = await _ocrService.extractText(_imageFile!.path);
        setState(() {
          _ocrText = textToSearch;
        });
      }

      if (textToSearch.trim().isEmpty) {
        setState(() {
          _isLoading = false;
          _statusMessage = "状态: OCR未识别到文本";
        });
        _showErrorDialog("未能从图片中识别出文本。");
        return;
      }

      setState(() {
        _statusMessage = "状态: 正在匹配题目...";
      });

      List<MatchResult> results = _matcherService!.findBestMatch(textToSearch, topN: 3);

      setState(() {
        _matchResults = results;
        _isLoading = false;
        _statusMessage = "状态: 匹配完成";
      });

    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = "状态: 搜题过程发生错误";
      });
      _showErrorDialog("发生错误: $e");
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("提示"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("确定"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("拍照搜题助手 (离线版)"),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          // 状态栏
          Container(
            padding: const EdgeInsets.all(8.0),
            color: Colors.blue.shade50,
            width: double.infinity,
            child: Text(
              _statusMessage,
              style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
            ),
          ),
          
          // 操作按钮区
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _loadExcel,
                  icon: const Icon(Icons.file_upload),
                  label: const Text("加载题库"),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text("拍照"),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.image),
                  label: const Text("相册"),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _searchQuestion,
                  icon: const Icon(Icons.search),
                  label: const Text("搜题"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // 主内容区
          Expanded(
            child: Row(
              children: [
                // 左半部分: 图片与OCR
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Container(
                          margin: const EdgeInsets.all(8.0),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            color: Colors.grey.shade200,
                          ),
                          child: _imageFile == null
                              ? const Center(child: Text("图片显示区域"))
                              : Image.file(_imageFile!, fit: BoxFit.contain),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text("OCR识别文本:", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Container(
                          margin: const EdgeInsets.all(8.0),
                          padding: const EdgeInsets.all(8.0),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                          ),
                          child: SingleChildScrollView(
                            child: Text(_ocrText.isEmpty ? "识别结果将显示在这里..." : _ocrText),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // 右半部分: 匹配结果
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text("匹配结果 (自动提取正确答案内容):", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.all(8.0),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                          ),
                          child: _isLoading 
                              ? const Center(child: CircularProgressAppIndicator())
                              : _matchResults.isEmpty
                                  ? const Center(child: Text("暂无匹配结果"))
                                  : ListView.builder(
                                      itemCount: _matchResults.length,
                                      itemBuilder: (context, index) {
                                        var res = _matchResults[index];
                                        var q = res.question;
                                        return Card(
                                          margin: const EdgeInsets.all(8.0),
                                          child: Padding(
                                            padding: const EdgeInsets.all(12.0),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text("=== 匹配结果 ${index + 1} (匹配度: ${res.score.toStringAsFixed(1)}%) ===", 
                                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                                const SizedBox(height: 8),
                                                Text("【题型】 ${q.type}"),
                                                Text("【题目】 ${q.question}", style: const TextStyle(fontSize: 16)),
                                                const SizedBox(height: 8),
                                                if (q.options.isNotEmpty) ...[
                                                  const Text("【题库选项】", style: TextStyle(fontWeight: FontWeight.bold)),
                                                  ...q.options.entries.map((e) => Text("  ${e.key}: ${e.value}")),
                                                  const SizedBox(height: 8),
                                                ],
                                                Text("【正确答案标识】 ${q.answerKeys.join(', ')}"),
                                                const SizedBox(height: 8),
                                                const Text("★【正确答案内容】★", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                                                if (q.answerText.isNotEmpty)
                                                  ...q.answerText.map((e) => Text("👉 $e", style: const TextStyle(fontSize: 16, color: Colors.red)))
                                                else
                                                  const Text("👉 (无法提取内容，可能是选项缺失)", style: TextStyle(color: Colors.red)),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CircularProgressAppIndicator extends StatelessWidget {
  const CircularProgressAppIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const CircularProgressIndicator();
  }
}
