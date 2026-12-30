import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/job_provider.dart';
import '../utils/profile_gate.dart';
import '../widgets/application_card.dart';
import 'job_detail_screen.dart';

class ApplicationsScreen extends StatelessWidget {
  const ApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JobProvider>(context);
    final apps = provider.applications;

    return Scaffold(
      backgroundColor: DohiveTheme.background,
      appBar: CupertinoNavigationBar(
        backgroundColor: Colors.white.withValues(alpha: 0.9),
        middle: const Text('My Applications'),
      ),
      body: SafeArea(
        child: apps.isEmpty
            ? const Center(
                child: Text('No applications submitted yet.'),
              )
            : ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                itemCount: apps.length,
                itemBuilder: (context, index) {
                  final app = apps[index];
                  final matchedJob = provider.findJobById(app.jobId);
                  return ApplicationCard(
                    application: app,
                    onTap: matchedJob == null
                        ? null
                        : () async {
                            final allowed = await ensureProfileCompleted(context);
                            if (!allowed || !context.mounted) return;
                            Navigator.push(
                              context,
                              CupertinoPageRoute(
                                builder: (_) => JobDetailScreen(job: matchedJob),
                              ),
                            );
                          },
                  );
                },
              ),
      ),
    );
  }
}
