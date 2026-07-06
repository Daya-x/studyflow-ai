import 'package:flutter/material.dart';
import 'package:studyflow_ai/app/study_flow_app.dart';

/// Keeps the root widget replaceable for integration and widget tests.
class StudyFlowBootstrap extends StatefulWidget {
  /// Creates the application bootstrap widget.
  const StudyFlowBootstrap({super.key});

  @override
  State<StudyFlowBootstrap> createState() => _StudyFlowBootstrapState();
}

class _StudyFlowBootstrapState extends State<StudyFlowBootstrap> {
  var _launchComplete = false;

  @override
  Widget build(BuildContext context) {
    if (_launchComplete) return const StudyFlowApp();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _DeepLinkLaunchScreen(
        onComplete: () => setState(() => _launchComplete = true),
      ),
    );
  }
}

class _DeepLinkLaunchScreen extends StatefulWidget {
  const _DeepLinkLaunchScreen({required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<_DeepLinkLaunchScreen> createState() => _DeepLinkLaunchScreenState();
}

class _DeepLinkLaunchScreenState extends State<_DeepLinkLaunchScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) widget.onComplete();
          });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('deepLinkLaunchScreen'),
      backgroundColor: Colors.black,
      body: Semantics(
        image: true,
        label: 'DeepLink StudyFlow AI',
        child: Center(
          child: Image.asset(
            'assets/branding/studyflow_launch.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    );
  }
}
