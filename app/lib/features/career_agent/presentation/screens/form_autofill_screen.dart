import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/presentation/theme.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/career_agent.dart';
import '../providers/form_agent_provider.dart';
import '../providers/form_automation_provider.dart';
import '../widgets/form_fill_report_card.dart';

/// Drafts answers for the questions of an external application form. The
/// candidate reviews them, pastes them in the portal and the submission is
/// recorded in the ATS log (#53).
class FormAutofillScreen extends StatefulWidget {
  final Vacancy? vacancy;

  const FormAutofillScreen({super.key, this.vacancy});

  @override
  State<FormAutofillScreen> createState() => _FormAutofillScreenState();
}

class _FormAutofillScreenState extends State<FormAutofillScreen> {
  final _urlController = TextEditingController();
  final _questionsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FormAgentProvider>().resetDrafts();
      context.read<FormAutomationProvider?>()?.reset();
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    _questionsController.dispose();
    super.dispose();
  }

  String? get _userId => context.read<AuthProvider>().candidate?.id;

  String? get _formUrl {
    final url = _urlController.text.trim();
    return url.isEmpty ? null : url;
  }

  Future<void> _draft() async {
    final userId = _userId;
    if (userId == null) return;
    FocusScope.of(context).unfocus();
    await context.read<FormAgentProvider>().draftAnswers(
      userId: userId,
      vacancyId: widget.vacancy?.id,
      rawQuestions: _questionsController.text,
      formUrl: _formUrl,
    );
  }

  /// Playwright opens the page, lists its questions and the agent drafts
  /// the answers right away.
  Future<void> _readForm(FormAutomationProvider automation) async {
    FocusScope.of(context).unfocus();
    final form = await automation.readForm(_urlController.text);
    if (form == null || !mounted) return;
    _questionsController.text = automation.questionsText;
    await _draft();
  }

  Future<void> _autofill(FormAutomationProvider automation) async {
    final userId = _userId;
    if (userId == null) return;
    await automation.fillForm(
      userId: userId,
      vacancyId: widget.vacancy?.id,
      drafts: context.read<FormAgentProvider>().drafts,
    );
  }

  Future<void> _copy(int index, FormAnswerDraft draft) async {
    final userId = _userId;
    final agent = context.read<FormAgentProvider>();
    await Clipboard.setData(ClipboardData(text: draft.answer));
    if (userId != null) {
      await agent.registerCopy(userId: userId, index: index);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Respuesta copiada'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveToBank(int index) async {
    final userId = _userId;
    if (userId == null) return;
    final ok = await context.read<FormAgentProvider>().saveDraftToBank(
      userId: userId,
      index: index,
    );
    if (!mounted || !ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Guardada en tus respuestas frecuentes'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _markSubmitted() async {
    final userId = _userId;
    if (userId == null) return;
    await context.read<FormAgentProvider>().markSubmitted(
      userId: userId,
      formUrl: _formUrl,
    );
  }

  @override
  Widget build(BuildContext context) {
    final agent = context.watch<FormAgentProvider>();
    final automation = context.watch<FormAutomationProvider?>();
    final vacancy = widget.vacancy;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Formulario externo',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            key: const Key('btn_open_ats_log'),
            tooltip: 'Bitácora ATS',
            icon: const Icon(Icons.history, color: DjColors.ink, size: 20),
            onPressed: () => Navigator.pushNamed(context, '/profile/ats-log'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            SectionHead(
              title: vacancy == null
                  ? 'Diligencia un formulario'
                  : 'Postulación a ${vacancy.titulo}',
              sub:
                  'Pega las preguntas del portal de la empresa, una por línea. Usamos primero tus respuestas frecuentes y el agente redacta el resto para que las revises.',
            ),
            const SizedBox(height: 20),
            if (agent.error != null) ...[
              AuthErrorBanner(error: agent.error),
              const SizedBox(height: 16),
            ],
            if (automation?.error != null) ...[
              AuthErrorBanner(error: automation!.error),
              const SizedBox(height: 16),
            ],
            DjCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('field_form_url'),
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Enlace del formulario (opcional)',
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),
                  if (automation != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const Key('btn_use_demo_form'),
                        onPressed: automation.busy
                            ? null
                            : () => setState(
                                () => _urlController.text =
                                    demoApplicationFormUrl,
                              ),
                        icon: const Icon(Icons.science_outlined, size: 18),
                        label: const Text('Usar formulario de prueba'),
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const Key('btn_read_form'),
                      onPressed: automation.busy || agent.drafting
                          ? null
                          : () => _readForm(automation),
                      icon: automation.reading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.travel_explore, size: 18),
                      label: Text(
                        automation.reading
                            ? 'Abriendo el formulario en el navegador...'
                            : 'Leer preguntas desde el enlace',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        foregroundColor: DjColors.navy,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(23),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('field_form_questions'),
                    controller: _questionsController,
                    minLines: 4,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      labelText: 'Preguntas del formulario',
                      hintText:
                          '¿Cuál es tu expectativa salarial?\n¿Por qué quieres trabajar con nosotros?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('btn_draft_answers'),
                    onPressed: agent.drafting ? null : _draft,
                    icon: agent.drafting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome, size: 18),
                    label: Text(
                      agent.drafting
                          ? 'Redactando respuestas...'
                          : 'Diligenciar con el agente',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: DjColors.navy,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ...List.generate(agent.drafts.length, (index) {
              final draft = agent.drafts[index];
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _DraftCard(
                  key: ValueKey('draft_${index}_${draft.question}'),
                  index: index,
                  draft: draft,
                  onChanged: (value) => agent.updateDraft(index, value),
                  onCopy: () => _copy(index, draft),
                  onSaveToBank: () => _saveToBank(index),
                ),
              );
            }),
            if (agent.drafts.isNotEmpty &&
                automation?.form != null &&
                automation!.form!.fields.length == agent.drafts.length) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('btn_autofill_form'),
                onPressed: automation.busy ? null : () => _autofill(automation),
                icon: automation.filling
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.smart_toy_outlined, size: 18),
                label: Text(
                  automation.filling
                      ? 'Playwright está llenando el formulario...'
                      : 'Llenar el formulario en el portal',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: DjColors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
              ),
            ],
            if (automation?.report != null) ...[
              const SizedBox(height: 16),
              FormFillReportCard(report: automation!.report!),
            ],
            if (agent.drafts.isNotEmpty) ...[
              const SizedBox(height: 20),
              if (agent.submitted)
                const DjCard(
                  key: Key('form_submitted_confirmation'),
                  child: Row(
                    children: [
                      Icon(Icons.verified_outlined, color: DjColors.green),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Envío registrado en tu bitácora ATS con todas las respuestas.',
                          style: TextStyle(color: DjColors.ink, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                )
              else
                OutlinedButton.icon(
                  key: const Key('btn_mark_form_submitted'),
                  onPressed: _markSubmitted,
                  icon: const Icon(Icons.task_alt, size: 18),
                  label: const Text('Ya envié el formulario'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    foregroundColor: DjColors.navy,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DraftCard extends StatelessWidget {
  final int index;
  final FormAnswerDraft draft;
  final ValueChanged<String> onChanged;
  final VoidCallback onCopy;
  final VoidCallback onSaveToBank;

  const _DraftCard({
    super.key,
    required this.index,
    required this.draft,
    required this.onChanged,
    required this.onCopy,
    required this.onSaveToBank,
  });

  @override
  Widget build(BuildContext context) {
    final fromBank = draft.source == AnswerSources.savedAnswer;
    return DjCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  draft.question,
                  style: const TextStyle(
                    color: DjColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                key: Key('draft_source_$index'),
                label: fromBank ? 'Tus respuestas' : 'Agente IA',
                fg: fromBank ? DjColors.green : DjColors.blue,
                bg: fromBank ? DjColors.greenBg : DjColors.tint,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            key: Key('draft_answer_$index'),
            initialValue: draft.answer,
            minLines: 2,
            maxLines: 8,
            onChanged: onChanged,
            decoration: InputDecoration(
              filled: true,
              fillColor: draft.needsInput ? DjColors.amberBg : DjColors.wash,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!fromBank)
                TextButton.icon(
                  key: Key('btn_save_draft_$index'),
                  onPressed: onSaveToBank,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Guardar'),
                ),
              TextButton.icon(
                key: Key('btn_copy_draft_$index'),
                onPressed: onCopy,
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copiar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
