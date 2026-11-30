import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/auth_error_banner.dart';
import '../../../../core/presentation/theme.dart';
import '../../../vacancies/domain/entities/vacancy.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/services/ats_scorer.dart';
import '../providers/documents_agent_provider.dart';

/// Adapts the candidate's resume and writes a cover letter for one vacancy,
/// showing the ATS score before and after (#52).
class TailorDocumentsScreen extends StatefulWidget {
  final Vacancy vacancy;

  /// Returns the bytes of the resume the candidate picks, or null when they
  /// cancel. Tests replace the system file picker through it.
  final Future<List<int>?> Function() pickResumeFile;

  const TailorDocumentsScreen({
    super.key,
    required this.vacancy,
    this.pickResumeFile = pickResumeFromDevice,
  });

  @override
  State<TailorDocumentsScreen> createState() => _TailorDocumentsScreenState();
}

class _TailorDocumentsScreenState extends State<TailorDocumentsScreen> {
  final _resumeController = TextEditingController();
  bool _editingResume = false;
  bool _showCoverLetter = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().candidate?.id;
      if (userId == null) return;
      final agent = context.read<DocumentsAgentProvider>();
      agent.clearMessages();
      await agent.loadBaseResume(userId);
      if (!mounted) return;
      setState(() {
        _resumeController.text = agent.baseResume ?? '';
        _editingResume = !agent.hasBaseResume;
      });
    });
  }

  @override
  void dispose() {
    _resumeController.dispose();
    super.dispose();
  }

  String? get _userId => context.read<AuthProvider>().candidate?.id;

  Future<void> _saveResume() async {
    final userId = _userId;
    if (userId == null) return;
    final ok = await context.read<DocumentsAgentProvider>().saveBaseResume(
      userId: userId,
      text: _resumeController.text,
    );
    if (ok && mounted) setState(() => _editingResume = false);
  }

  Future<void> _uploadResume() async {
    final bytes = await widget.pickResumeFile();
    if (bytes == null || !mounted) return;
    final text = await context.read<DocumentsAgentProvider>().readResumeFile(
      bytes,
    );
    if (text == null || !mounted) return;
    setState(() {
      _resumeController.text = text;
      _editingResume = true;
    });
  }

  Future<void> _tailor() async {
    final userId = _userId;
    if (userId == null) return;
    await context.read<DocumentsAgentProvider>().tailor(
      userId: userId,
      vacancy: widget.vacancy,
    );
  }

  Future<void> _copy(String label, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copiada al portapapeles'),
        backgroundColor: DjColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agent = context.watch<DocumentsAgentProvider>();
    final result = agent.resultFor(widget.vacancy.id);
    final company = widget.vacancy.empresa?.nombre ?? 'la empresa';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: FrostedTop(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Center(child: CircleBack(onTap: () => Navigator.pop(context))),
        ),
        title: const Text(
          'Adaptar CV y carta',
          style: TextStyle(
            color: DjColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            SectionHead(
              title: widget.vacancy.titulo,
              sub:
                  'El agente reescribe tu hoja de vida con las palabras clave de $company y redacta tu carta de presentación. Nunca inventa experiencia.',
            ),
            const SizedBox(height: 20),
            if (agent.error != null) ...[
              AuthErrorBanner(error: agent.error),
              const SizedBox(height: 16),
            ],
            if (agent.warning != null) ...[
              _WarningBanner(text: agent.warning!),
              const SizedBox(height: 16),
            ],
            _buildResumeCard(agent),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                key: const Key('btn_tailor_documents'),
                onPressed:
                    agent.tailoring || _editingResume || !agent.hasBaseResume
                    ? null
                    : _tailor,
                icon: agent.tailoring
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
                  agent.tailoring
                      ? 'El agente está adaptando tus documentos...'
                      : result == null
                      ? 'Adaptar con IA'
                      : 'Generar de nuevo',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: DjColors.navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
              ),
            ),
            if (result != null &&
                agent.initialScore != null &&
                agent.finalScore != null) ...[
              const SizedBox(height: 24),
              _AtsScoreCard(
                initial: agent.initialScore!,
                tailored: agent.finalScore!,
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                key: const Key('documents_switch'),
                segments: const [
                  ButtonSegment(value: false, label: Text('Hoja de vida')),
                  ButtonSegment(value: true, label: Text('Carta')),
                ],
                selected: {_showCoverLetter},
                onSelectionChanged: (value) =>
                    setState(() => _showCoverLetter = value.first),
              ),
              const SizedBox(height: 12),
              DjCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _showCoverLetter
                                ? 'Carta de presentación'
                                : 'Hoja de vida adaptada',
                            style: const TextStyle(
                              color: DjColors.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('btn_copy_document'),
                          tooltip: 'Copiar',
                          icon: const Icon(Icons.copy, color: DjColors.navy),
                          onPressed: () => _copy(
                            _showCoverLetter ? 'Carta' : 'Hoja de vida',
                            _showCoverLetter
                                ? result.coverLetter
                                : result.resume,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _showCoverLetter ? result.coverLetter : result.resume,
                      key: const Key('tailored_document_text'),
                      style: const TextStyle(
                        color: DjColors.ink,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResumeCard(DocumentsAgentProvider agent) {
    if (agent.loadingResume) {
      return const DjCard(
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(DjColors.navy),
          ),
        ),
      );
    }

    return DjCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tu hoja de vida base',
                  style: TextStyle(
                    color: DjColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!_editingResume)
                TextButton(
                  key: const Key('btn_edit_base_resume'),
                  onPressed: () => setState(() => _editingResume = true),
                  child: const Text('Editar'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_editingResume) ...[
            OutlinedButton.icon(
              key: const Key('btn_upload_resume'),
              onPressed: agent.readingFile ? null : _uploadResume,
              icon: agent.readingFile
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file_rounded),
              label: Text(
                agent.readingFile
                    ? 'Leyendo el archivo...'
                    : 'Subir PDF o Word (.docx)',
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Lo convertimos a texto para que lo revises antes de guardarlo.',
              style: TextStyle(color: DjColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('field_base_resume'),
              controller: _resumeController,
              minLines: 6,
              maxLines: 14,
              maxLength: maxBaseResumeLength,
              decoration: InputDecoration(
                hintText:
                    'O pega aquí el texto de tu hoja de vida: perfil, experiencia, educación y habilidades.',
                filled: true,
                fillColor: DjColors.wash,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('btn_save_base_resume'),
              onPressed: agent.savingResume ? null : _saveResume,
              child: Text(
                agent.savingResume ? 'Guardando...' : 'Guardar hoja de vida',
              ),
            ),
          ] else
            Text(
              agent.baseResume ?? '',
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: DjColors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }
}

class _AtsScoreCard extends StatelessWidget {
  final AtsScore initial;
  final AtsScore tailored;

  const _AtsScoreCard({required this.initial, required this.tailored});

  @override
  Widget build(BuildContext context) {
    return DjCard(
      key: const Key('ats_score_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Puntaje ATS estimado',
            style: TextStyle(
              color: DjColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _ScoreBubble(label: 'Antes', score: initial.score),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(Icons.arrow_forward, color: DjColors.muted),
              ),
              _ScoreBubble(
                label: 'Después',
                score: tailored.score,
                highlight: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Mide qué palabras clave de la vacante aparecen en tu hoja de vida.',
            style: TextStyle(color: DjColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ...tailored.covered.map(
                (k) => StatusPill(
                  label: k,
                  fg: DjColors.green,
                  bg: DjColors.greenBg,
                ),
              ),
              ...tailored.missing.map(
                (k) => StatusPill(
                  label: k,
                  fg: DjColors.amberInk,
                  bg: DjColors.amberBg,
                ),
              ),
            ],
          ),
          if (tailored.missing.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Las palabras en amarillo no aparecen porque no hacen parte de tu experiencia. Agrégalas solo si es cierto.',
              style: TextStyle(
                color: DjColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScoreBubble extends StatelessWidget {
  final String label;
  final int score;
  final bool highlight;

  const _ScoreBubble({
    required this.label,
    required this.score,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$score',
          key: Key('ats_score_${label.toLowerCase()}'),
          style: TextStyle(
            color: highlight ? DjColors.green : DjColors.ink,
            fontSize: 30,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: DjColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _WarningBanner extends StatelessWidget {
  final String text;

  const _WarningBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: DjColors.amberBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DjColors.amberLine),
      ),
      child: Text(
        text,
        style: const TextStyle(color: DjColors.amberInk, fontSize: 13),
      ),
    );
  }
}

/// Opens the system picker limited to PDF and Word files.
Future<List<int>?> pickResumeFromDevice() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf', 'docx'],
  );
  return file?.readAsBytes();
}
