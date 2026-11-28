import 'package:flutter/material.dart';
import 'package:pallijob/screens/chat/application_chat_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'employer_applications_screen.dart';
import 'employer_presentation.dart';

class EmployerMessagesScreen extends StatefulWidget {
  const EmployerMessagesScreen({
    super.key,
    required this.applicationsService,
    this.chatService = const FirestoreApplicationChatService(),
  });

  final EmployerApplicationsService applicationsService;
  final ApplicationChatService chatService;

  @override
  State<EmployerMessagesScreen> createState() => _EmployerMessagesScreenState();
}

class _EmployerMessagesScreenState extends State<EmployerMessagesScreen> {
  late Future<List<EmployerApplication>> _applications;

  @override
  void initState() {
    super.initState();
    _applications = widget.applicationsService.loadApplications();
  }

  Future<void> _refresh() async {
    final applications = widget.applicationsService.loadApplications();
    setState(() => _applications = applications);
    try {
      await applications;
    } catch (_) {
      // FutureBuilder displays the request error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: employerAppBar(
        context,
        '메시지',
        actions: [
          IconButton(
            tooltip: '새로고침',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<EmployerApplication>>(
          future: _applications,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: '대화 목록을 불러오는 중',
                ),
              );
            }

            if (snapshot.hasError) {
              final error = snapshot.error;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error is EmployerApplicationsException
                            ? error.message
                            : '대화 목록을 불러오지 못했습니다.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final conversations = snapshot.requireData
                .where((application) => application.canChat)
                .toList();
            if (conversations.isEmpty) {
              return const Center(child: Text('아직 이용할 수 있는 대화가 없습니다.'));
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: conversations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final application = conversations[index];
                return Card(
                  margin: EdgeInsets.zero,
                  color: OceanBlue.surface,
                  elevation: 0,
                  shape: OceanBlue.cardShape,
                  child: ListTile(
                    shape: OceanBlue.cardShape,
                    leading: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: OceanBlue.primary,
                    ),
                    title: Text(application.applicantLabel),
                    subtitle: Text(application.jobTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => ApplicationChatScreen(
                          applicationId: application.id,
                          chatService: widget.chatService,
                          uiRole: ChatParticipantRole.employer,
                        ),
                      ),
                    ),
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
