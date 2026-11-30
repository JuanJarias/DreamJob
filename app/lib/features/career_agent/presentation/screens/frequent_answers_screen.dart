import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/career_agent.dart';
import '../providers/form_agent_provider.dart';

/// Bank of answers the agent reuses in external forms (#53).
class FrequentAnswersScreen extends StatefulWidget {
  const FrequentAnswersScreen({super.key});

  @override
  State<FrequentAnswersScreen> createState() => _FrequentAnswersScreenState();
}

class _FrequentAnswersScreenState extends State<FrequentAnswersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().candidate?.id;
      if (userId == null) return;
      context.read<FormAgentProvider>().loadFaq(userId, forceRefresh: true);
    });
  }

  Future<void> _openEditor([FrequentAnswer? existing]) async {
    final userId = context.read<AuthProvider>().candidate?.id;
    if (userId == null) return;
    final agent = context.read<FormAgentProvider>();
    agent.clearError();
    final questionController = TextEditingController(
      text: existing?.question ?? '',
    );
    final answerController = TextEditingController(
      text: existing?.answer ?? '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              existing == null ? 'Nueva respuesta' : 'Editar respuesta',
              style: const TextStyle(
                color: DjColors.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('field_faq_question'),
              controller: questionController,
              maxLength: 300,
              decoration: const InputDecoration(labelText: 'Pregunta'),
            ),
            TextField(
              key: const Key('field_faq_answer'),
              controller: answerController,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              decoration: const InputDecoration(labelText: 'Respuesta'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('btn_save_faq'),
              onPressed: () async {
                final ok = await agent.saveFaq(
                  userId: userId,
                  id: existing?.id,
                  question: questionController.text,
                  answer: answerController.text,
                );
                if (ok && sheetContext.mounted) Navigator.pop(sheetContext);
              },
              style: FilledButton.styleFrom(
                backgroundColor: DjColors.navy,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    questionController.dispose();
    answerController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agent = context.watch<FormAgentProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Respuestas frecuentes',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('btn_add_faq'),
        onPressed: () => _openEditor(),
        backgroundColor: DjColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
          children: [
            const SectionHead(
              title: 'Tu banco de respuestas',
              sub:
                  'El agente usa estas respuestas tal cual cuando un formulario hace una pregunta parecida.',
            ),
            const SizedBox(height: 20),
            if (agent.error != null) ...[
              AuthErrorBanner(error: agent.error),
              const SizedBox(height: 16),
            ],
            if (agent.loadingFaq && agent.faq.isEmpty)
              const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
                ),
              )
            else if (agent.faq.isEmpty)
              const DjCard(
                key: Key('faq_empty'),
                child: Text(
                  'Aún no tienes respuestas guardadas. Agrega las que más te piden: expectativa salarial, disponibilidad, motivación.',
                  style: TextStyle(
                    color: DjColors.muted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              )
            else
              ...agent.faq.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DjCard(
                    key: Key('faq_${entry.id}'),
                    padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.question,
                                style: const TextStyle(
                                  color: DjColors.ink,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.answer,
                                style: const TextStyle(
                                  color: DjColors.muted,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Editar',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _openEditor(entry),
                        ),
                        IconButton(
                          key: Key('btn_delete_faq_${entry.id}'),
                          tooltip: 'Eliminar',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: DjColors.errorInk,
                          ),
                          onPressed: () => agent.deleteFaq(entry.id),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
