import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/task_model.dart';
import '../models/schedule_analysis.dart';

class AiScheduleService extends ChangeNotifier {

  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  final String _apiKey = '';


  Future<void> analyzeSchedule(List<TaskModel> tasks) async{

    if(_apiKey.isEmpty || tasks.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final tasksJson = jsonEncode(tasks.map((t) => t.toJson()).toList());
      final promt = '''
      
      You are an expert student scheduling assistant. the user has procided the following tasks for their day in JSON format: $tasksJson
      
      Your job is to analyze these tasks, identify any overlaps or conflicts in their start and end time and suggest a better balanced schedule.
      
      Please provide exactly 4 sections of mark down text:
      
      1. ### Detected Conflicts
      List any Scheduling conflicts
      2. Ranked tasks
      3. ### Recommended Schedule
      Procide a revised daily timeline view adhjusting the task time.
      4. ### Explaination
      Explain why this recommendation was made.
      ''';

      final content = [Content.text(promt)];

      final response = await model.generateContent(content);

      _currentAnalysis = _parseResponse(response.text ?? '');


    } catch (e) {
      _errorMessage = 'Failed: $e';
    }finally {
      _isLoading = false;
      notifyListeners();

    }
  }
  ScheduleAnalysis _parseResponse (String fullText) {

    String conflicts = "",
        rankedTasks = "",
        recommendedSchedule = "",
        explanation = "";


    final sections = fullText.split('### ');

    for (var section in sections) {
      if (section.startsWith('Detected Conflicts'))
        conflicts = section.replaceFirst('Detected Conflicts','').trim();

        else if (section.startsWith('Ranked Task'))
          rankedTasks = section.replaceFirst('Ranked Tasks','').trim();

        else if (section.startsWith('Recommended Schedule'))
          recommendedSchedule = section
            .replaceFirst('Recommended Schedule', '')
            .trim();
        else if (section.startsWith('Explanation'))
            explanation = section.replaceFirst('Explanation','').trim();
    }

    return ScheduleAnalysis(
        conflicts: conflicts,
        explanation: explanation,
        rankedTask: rankedTasks,
        recommendedSchedule: recommendedSchedule
    );
  }
}
