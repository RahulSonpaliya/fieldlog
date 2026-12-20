import 'package:flutter/material.dart';

import 'visits_controller.dart';
import 'today_screen.dart';
import 'style.dart';

class Fieldlog extends StatefulWidget {
  const Fieldlog({required this.createController, super.key});
  final Future<VisitsController> Function() createController;
  @override
  State<Fieldlog> createState() => _FieldlogState();
}

class _FieldlogState extends State<Fieldlog> with WidgetsBindingObserver {
  VisitsController? controller;
  late Future<VisitsController> loading;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loading = load();
  }

  Future<VisitsController> load() async {
    final instance = await widget.createController();
    try {
      await instance.start();
    } catch (_) {
      instance.dispose();
      rethrow;
    }
    if (mounted) {
      controller = instance;
    } else {
      instance.dispose();
    }
    return instance;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) controller?.check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fieldlog',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: green,
        surface: paper,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    home: FutureBuilder<VisitsController>(
      future: loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => setState(() => loading = load()),
                child: const Text('Could not load visits. Tap to retry.'),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return TodayScreen(snapshot.requireData);
      },
    ),
  );
}
