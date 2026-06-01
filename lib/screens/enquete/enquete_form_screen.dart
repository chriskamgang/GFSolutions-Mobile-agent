import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../../config/theme.dart';
import '../../db/local_database.dart';
import '../../models/survey.dart';
import '../../services/location_service.dart';

class EnqueteFormScreen extends StatefulWidget {
  final String templateId;

  const EnqueteFormScreen({super.key, required this.templateId});

  @override
  State<EnqueteFormScreen> createState() => _EnqueteFormScreenState();
}

class _EnqueteFormScreenState extends State<EnqueteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _db = LocalDatabase();
  final _picker = ImagePicker();

  late SurveyTemplate _template;
  bool _templateFound = false;

  // Reponses dynamiques
  final Map<String, dynamic> _answers = {};

  // Recherche client
  final _clientSearchCtrl = TextEditingController();
  Map<String, dynamic>? _selectedClient;
  List<Map<String, dynamic>> _clientResults = [];
  bool _searchingClient = false;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final match = SurveyTemplates.all.where((t) => t.id == widget.templateId);
    if (match.isNotEmpty) {
      _template = match.first;
      _templateFound = true;
      // Initialiser les valeurs par defaut
      for (final q in _template.questions) {
        if (q.type == 'BOOLEAN') {
          _answers[q.id] = false;
        } else if (q.type == 'RATING') {
          _answers[q.id] = 0;
        } else if (q.type == 'MULTI_SELECT') {
          _answers[q.id] = <String>[];
        }
      }
    }
  }

  @override
  void dispose() {
    _clientSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchClient(String query) async {
    if (query.length < 2) {
      setState(() => _clientResults = []);
      return;
    }
    setState(() => _searchingClient = true);
    final results = await _db.searchCachedClients(query);
    if (mounted) {
      setState(() {
        _clientResults = results;
        _searchingClient = false;
      });
    }
  }

  Future<void> _takePhoto(String questionId) async {
    final xFile = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    if (xFile == null) return;

    final appDir = Directory(
        '/data/user/0/com.gfs.agent_terrain/app_flutter/survey_photos');
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }

    final uuid = const Uuid().v4();
    final ext = p.extension(xFile.path);
    final destPath = p.join(appDir.path, '$uuid$ext');
    await File(xFile.path).copy(destPath);

    setState(() {
      _answers[questionId] = destPath;
    });
  }

  Future<void> _pickDate(String questionId) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('fr', 'FR'),
    );
    if (picked != null) {
      setState(() {
        _answers[questionId] = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  bool _validate() {
    if (!_formKey.currentState!.validate()) return false;

    for (final q in _template.questions) {
      if (!q.required) continue;
      final answer = _answers[q.id];

      if (q.type == 'RATING' && (answer == null || answer == 0)) {
        _showValidationError('Veuillez noter: "${q.label}"');
        return false;
      }
      if (q.type == 'SELECT' && (answer == null || answer.toString().isEmpty)) {
        _showValidationError('Veuillez selectionner: "${q.label}"');
        return false;
      }
      if (q.type == 'TEXT' &&
          (answer == null || answer.toString().trim().isEmpty)) {
        // Gere par TextFormField validator
        return false;
      }
    }
    return true;
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _submit() async {
    if (!_validate()) return;

    setState(() => _saving = true);

    try {
      final position = await LocationService().getCurrentPosition();

      final clientName = _selectedClient != null
          ? (_selectedClient!['raisonSociale']?.toString().isNotEmpty == true
              ? _selectedClient!['raisonSociale']
              : '${_selectedClient!['firstName']} ${_selectedClient!['lastName']}')
          : null;

      final survey = SurveyResponse(
        templateId: _template.id,
        templateTitle: _template.title,
        clientId: _selectedClient?['id']?.toString(),
        clientName: clientName,
        answers: Map<String, dynamic>.from(_answers),
        latitude: position?.latitude,
        longitude: position?.longitude,
      );

      await _db.insertSurvey(survey);

      if (mounted) {
        _showSuccessDialog(survey);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSuccessDialog(SurveyResponse survey) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: AppColors.success, size: 56),
        title: const Text('Enquete enregistree'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _receiptLine('Type', survey.templateTitle),
            if (survey.clientName != null)
              _receiptLine('Client', survey.clientName!),
            _receiptLine(
                'Questions',
                '${survey.answers.length}/${_template.questions.length} repondue${survey.answers.length > 1 ? 's' : ''}'),
            if (survey.latitude != null && survey.longitude != null)
              _receiptLine('GPS',
                  '${survey.latitude!.toStringAsFixed(5)}, ${survey.longitude!.toStringAsFixed(5)}'),
            _receiptLine('Statut', 'En attente de sync'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Retour aux enquetes'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _resetForm();
            },
            child: const Text('Nouvelle enquete'),
          ),
        ],
      ),
    );
  }

  Widget _receiptLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
                textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  void _resetForm() {
    setState(() {
      _answers.clear();
      _selectedClient = null;
      _clientSearchCtrl.clear();
      _clientResults = [];
      for (final q in _template.questions) {
        if (q.type == 'BOOLEAN') {
          _answers[q.id] = false;
        } else if (q.type == 'RATING') {
          _answers[q.id] = 0;
        } else if (q.type == 'MULTI_SELECT') {
          _answers[q.id] = <String>[];
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_templateFound) {
      return Scaffold(
        appBar: AppBar(title: const Text('Enquete')),
        body: const Center(
          child: Text('Modele d\'enquete introuvable',
              style: TextStyle(fontSize: 16, color: Colors.grey)),
        ),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_template.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Description
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _template.description,
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Client (optionnel)
              Text('Client (optionnel)',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildClientSearch(),
              const SizedBox(height: 20),

              // Questions
              Text('Questions',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...List.generate(_template.questions.length, (i) {
                final q = _template.questions[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildQuestion(q, i + 1),
                );
              }),

              const SizedBox(height: 8),

              // Bouton soumettre
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send),
                  label: Text(
                      _saving ? 'Enregistrement...' : 'Soumettre l\'enquete'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClientSearch() {
    if (_selectedClient != null) {
      final c = _selectedClient!;
      final name = c['raisonSociale']?.toString().isNotEmpty == true
          ? c['raisonSociale']
          : '${c['firstName']} ${c['lastName']}';
      return Card(
        color: Colors.green[50],
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.success,
                child: Text(name[0].toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    Text('${c['clientNumber'] ?? ''} - ${c['phone'] ?? ''}',
                        style:
                            TextStyle(fontSize: 11, color: Colors.grey[600])),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () =>
                    setState(() => _selectedClient = null),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        TextField(
          controller: _clientSearchCtrl,
          decoration: InputDecoration(
            hintText: 'Rechercher un client (nom, telephone)...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchingClient
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                        width: 18,
                        height: 18,
                        child:
                            CircularProgressIndicator(strokeWidth: 2)),
                  )
                : null,
          ),
          onChanged: _searchClient,
        ),
        if (_clientResults.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _clientResults.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: Colors.grey[100]),
              itemBuilder: (_, i) {
                final c = _clientResults[i];
                final name =
                    c['raisonSociale']?.toString().isNotEmpty == true
                        ? c['raisonSociale']
                        : '${c['firstName']} ${c['lastName']}';
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      name.toString().isNotEmpty
                          ? name[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 12),
                    ),
                  ),
                  title: Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  subtitle: Text(
                      '${c['clientNumber'] ?? ''} - ${c['phone'] ?? ''}',
                      style: const TextStyle(fontSize: 11)),
                  onTap: () {
                    setState(() {
                      _selectedClient = c;
                      _clientSearchCtrl.clear();
                      _clientResults = [];
                    });
                  },
                );
              },
            ),
          ),
        if (_clientResults.isEmpty &&
            _clientSearchCtrl.text.length >= 2 &&
            !_searchingClient)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('Aucun client trouve',
                style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          ),
      ],
    );
  }

  Widget _buildQuestion(SurveyQuestion question, int number) {
    final label =
        '$number. ${question.label}${question.required ? ' *' : ''}';

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 10),
            _buildQuestionWidget(question),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionWidget(SurveyQuestion question) {
    switch (question.type) {
      case 'TEXT':
        return _buildTextQuestion(question);
      case 'NUMBER':
        return _buildNumberQuestion(question);
      case 'SELECT':
        return _buildSelectQuestion(question);
      case 'MULTI_SELECT':
        return _buildMultiSelectQuestion(question);
      case 'RATING':
        return _buildRatingQuestion(question);
      case 'BOOLEAN':
        return _buildBooleanQuestion(question);
      case 'DATE':
        return _buildDateQuestion(question);
      case 'PHOTO':
        return _buildPhotoQuestion(question);
      default:
        return Text('Type de question inconnu: ${question.type}');
    }
  }

  Widget _buildTextQuestion(SurveyQuestion question) {
    return TextFormField(
      initialValue: _answers[question.id]?.toString(),
      decoration: const InputDecoration(
        hintText: 'Saisissez votre reponse...',
        prefixIcon: Icon(Icons.edit_note),
      ),
      maxLines: 3,
      minLines: 1,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (v) => _answers[question.id] = v,
      validator: question.required
          ? (v) =>
              v == null || v.trim().isEmpty ? 'Ce champ est requis' : null
          : null,
    );
  }

  Widget _buildNumberQuestion(SurveyQuestion question) {
    return TextFormField(
      initialValue: _answers[question.id]?.toString(),
      decoration: const InputDecoration(
        hintText: 'Saisissez un nombre...',
        prefixIcon: Icon(Icons.pin),
      ),
      keyboardType: TextInputType.number,
      onChanged: (v) => _answers[question.id] = v,
      validator: question.required
          ? (v) {
              if (v == null || v.trim().isEmpty) return 'Ce champ est requis';
              if (double.tryParse(v.replaceAll(' ', '')) == null) {
                return 'Nombre invalide';
              }
              return null;
            }
          : null,
    );
  }

  Widget _buildSelectQuestion(SurveyQuestion question) {
    return DropdownButtonFormField<String>(
      value: _answers[question.id] as String?,
      decoration: const InputDecoration(
        hintText: 'Selectionnez...',
        prefixIcon: Icon(Icons.list),
      ),
      isExpanded: true,
      items: (question.options ?? [])
          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
          .toList(),
      onChanged: (v) => setState(() => _answers[question.id] = v),
      validator: question.required
          ? (v) => v == null || v.isEmpty ? 'Selection requise' : null
          : null,
    );
  }

  Widget _buildMultiSelectQuestion(SurveyQuestion question) {
    final selected =
        (_answers[question.id] as List<String>?) ?? <String>[];

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: (question.options ?? []).map((option) {
        final isSelected = selected.contains(option);
        return FilterChip(
          label: Text(option, style: const TextStyle(fontSize: 12)),
          selected: isSelected,
          selectedColor: AppColors.accent.withValues(alpha: 0.2),
          checkmarkColor: AppColors.accent,
          onSelected: (val) {
            setState(() {
              final list =
                  List<String>.from(_answers[question.id] ?? <String>[]);
              if (val) {
                list.add(option);
              } else {
                list.remove(option);
              }
              _answers[question.id] = list;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildRatingQuestion(SurveyQuestion question) {
    final rating = (_answers[question.id] as int?) ?? 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final starIndex = i + 1;
        return GestureDetector(
          onTap: () => setState(() => _answers[question.id] = starIndex),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              starIndex <= rating ? Icons.star : Icons.star_border,
              color: starIndex <= rating ? AppColors.accent : Colors.grey[400],
              size: 36,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildBooleanQuestion(SurveyQuestion question) {
    final value = (_answers[question.id] as bool?) ?? false;

    return SwitchListTile(
      value: value,
      onChanged: (v) => setState(() => _answers[question.id] = v),
      title: Text(
        value ? 'Oui' : 'Non',
        style: TextStyle(
          color: value ? AppColors.success : Colors.grey[600],
          fontWeight: FontWeight.w600,
        ),
      ),
      activeColor: AppColors.success,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildDateQuestion(SurveyQuestion question) {
    final dateStr = _answers[question.id]?.toString() ?? '';

    return TextFormField(
      readOnly: true,
      controller: TextEditingController(text: dateStr),
      decoration: InputDecoration(
        hintText: 'Selectionnez une date...',
        prefixIcon: const Icon(Icons.calendar_today),
        suffixIcon: IconButton(
          icon: const Icon(Icons.event),
          onPressed: () => _pickDate(question.id),
        ),
      ),
      onTap: () => _pickDate(question.id),
      validator: question.required
          ? (v) =>
              v == null || v.isEmpty ? 'Date requise' : null
          : null,
    );
  }

  Widget _buildPhotoQuestion(SurveyQuestion question) {
    final photoPath = _answers[question.id]?.toString();

    if (photoPath != null && photoPath.isNotEmpty) {
      return InkWell(
        onTap: () => _takePhoto(question.id),
        borderRadius: BorderRadius.circular(12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              SizedBox(
                width: double.infinity,
                height: 180,
                child: Image.file(File(photoPath), fit: BoxFit.cover),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt,
                      size: 18, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => _takePhoto(question.id),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: 80,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo, color: AppColors.textSecondary),
            SizedBox(width: 8),
            Text(
              'Prendre une photo',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
