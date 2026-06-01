import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../db/local_database.dart';
import '../../models/survey.dart';

class EnqueteListScreen extends StatefulWidget {
  const EnqueteListScreen({super.key});

  @override
  State<EnqueteListScreen> createState() => _EnqueteListScreenState();
}

class _EnqueteListScreenState extends State<EnqueteListScreen> {
  final _db = LocalDatabase();
  List<SurveyResponse> _recentSurveys = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSurveys();
  }

  Future<void> _loadSurveys() async {
    setState(() => _loading = true);
    try {
      final surveys = await _db.getAllSurveys();
      if (mounted) {
        setState(() {
          _recentSurveys = surveys;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  IconData _templateIcon(String templateId) {
    switch (templateId) {
      case 'satisfaction_client':
        return Icons.sentiment_satisfied_alt;
      case 'evaluation_credit':
        return Icons.credit_score;
      case 'visite_garantie':
        return Icons.verified_user;
      case 'prospection_zone':
        return Icons.explore;
      default:
        return Icons.assignment;
    }
  }

  Color _templateColor(String templateId) {
    switch (templateId) {
      case 'satisfaction_client':
        return AppColors.success;
      case 'evaluation_credit':
        return AppColors.accent;
      case 'visite_garantie':
        return Colors.purple;
      case 'prospection_zone':
        return Colors.blue;
      default:
        return AppColors.primary;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'SYNCED':
        return AppColors.success;
      case 'FAILED':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'SYNCED':
        return 'Synchronise';
      case 'FAILED':
        return 'Echec';
      default:
        return 'En attente';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final templates = SurveyTemplates.all;

    return Scaffold(
      appBar: AppBar(title: const Text('Enquetes')),
      body: RefreshIndicator(
        onRefresh: _loadSurveys,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // === SECTION: Nouvelle enquete ===
              Text(
                'Nouvelle enquete',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.1,
                ),
                itemCount: templates.length,
                itemBuilder: (_, i) =>
                    _buildTemplateCard(context, templates[i]),
              ),
              const SizedBox(height: 24),

              // === SECTION: Enquetes recentes ===
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Enquetes recentes',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  if (_recentSurveys.isNotEmpty)
                    Text(
                      '${_recentSurveys.length} enquete${_recentSurveys.length > 1 ? 's' : ''}',
                      style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_recentSurveys.isEmpty)
                _buildEmptyState()
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _recentSurveys.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) =>
                      _buildSurveyItem(_recentSurveys[i]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateCard(BuildContext context, SurveyTemplate template) {
    final color = _templateColor(template.id);
    final icon = _templateIcon(template.id);

    return InkWell(
      onTap: () async {
        await context.push('/enquetes/form?templateId=${template.id}');
        _loadSurveys();
      },
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                template.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.grey[800],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${template.questions.length} questions',
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSurveyItem(SurveyResponse survey) {
    final dateStr =
        DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(survey.createdAt);
    final color = _templateColor(survey.templateId);
    final icon = _templateIcon(survey.templateId);
    final statusColor = _statusColor(survey.status);
    final statusLabel = _statusLabel(survey.status);

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    survey.templateTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (survey.clientName != null &&
                      survey.clientName!.isNotEmpty)
                    Text(
                      survey.clientName!,
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  Text(
                    dateStr,
                    style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.assignment_outlined, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'Aucune enquete remplie',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Selectionnez un modele ci-dessus pour commencer',
              style: TextStyle(color: Colors.grey[400], fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
