import 'package:flutter/material.dart';

class SurveyFormScreen extends StatelessWidget {
  final List<Map<String, dynamic>> voters;
  const SurveyFormScreen({super.key, required this.voters});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Survey Form'), leading: const BackButton()),
      body: const Center(child: Text('Survey Form — coming soon')),
    );
  }
}
