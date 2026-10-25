import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MyCompetitionsScreen extends ConsumerStatefulWidget {
  const MyCompetitionsScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _MyCompetitionsScreenState();
}

class _MyCompetitionsScreenState extends ConsumerState<MyCompetitionsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text("My Competitions Screen")));
  }
}
