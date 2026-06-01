class SurveyTemplate {
  final String id;
  final String title;
  final String description;
  final List<SurveyQuestion> questions;

  SurveyTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.questions,
  });
}

class SurveyQuestion {
  final String id;
  final String label;
  final String type; // TEXT, NUMBER, SELECT, MULTI_SELECT, RATING, BOOLEAN, DATE, PHOTO
  final bool required;
  final List<String>? options; // pour SELECT/MULTI_SELECT

  SurveyQuestion({
    required this.id,
    required this.label,
    required this.type,
    this.required = false,
    this.options,
  });
}

class SurveyResponse {
  final int? localId;
  final String templateId;
  final String templateTitle;
  final String? clientId;
  final String? clientName;
  final Map<String, dynamic> answers;
  final String status; // PENDING, SYNCED, FAILED
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  SurveyResponse({
    this.localId,
    required this.templateId,
    required this.templateTitle,
    this.clientId,
    this.clientName,
    required this.answers,
    this.status = 'PENDING',
    this.latitude,
    this.longitude,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'templateId': templateId,
        'templateTitle': templateTitle,
        'clientId': clientId,
        'clientName': clientName,
        'answers':
            answers.entries.map((e) => '${e.key}=${e.value}').join('||'),
        'status': status,
        'latitude': latitude,
        'longitude': longitude,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SurveyResponse.fromMap(Map<String, dynamic> map) {
    final answersStr = map['answers'] as String? ?? '';
    final answers = <String, dynamic>{};
    if (answersStr.isNotEmpty) {
      for (final part in answersStr.split('||')) {
        final idx = part.indexOf('=');
        if (idx > 0) {
          answers[part.substring(0, idx)] = part.substring(idx + 1);
        }
      }
    }
    return SurveyResponse(
      localId: map['id'] as int?,
      templateId: map['templateId'] ?? '',
      templateTitle: map['templateTitle'] ?? '',
      clientId: map['clientId'] as String?,
      clientName: map['clientName'] as String?,
      answers: answers,
      status: map['status'] ?? 'PENDING',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

// Templates predefinis
class SurveyTemplates {
  static final List<SurveyTemplate> all = [
    SurveyTemplate(
      id: 'satisfaction_client',
      title: 'Satisfaction Client',
      description: 'Enquete de satisfaction apres visite',
      questions: [
        SurveyQuestion(
          id: 'q1',
          label: 'Comment evaluez-vous nos services ?',
          type: 'RATING',
          required: true,
        ),
        SurveyQuestion(
          id: 'q2',
          label: 'Utilisez-vous le Mobile Money ?',
          type: 'BOOLEAN',
          required: true,
        ),
        SurveyQuestion(
          id: 'q3',
          label: 'Quel service aimeriez-vous voir ameliore ?',
          type: 'SELECT',
          options: [
            'Depot/Retrait',
            'Credits',
            'Epargne',
            'Service client',
            'Application mobile',
          ],
        ),
        SurveyQuestion(
          id: 'q4',
          label: 'Commentaires supplementaires',
          type: 'TEXT',
        ),
      ],
    ),
    SurveyTemplate(
      id: 'evaluation_credit',
      title: 'Evaluation Demande Credit',
      description: 'Visite de verification pour demande de credit',
      questions: [
        SurveyQuestion(
          id: 'q1',
          label: 'Le client exerce-t-il reellement l\'activite declaree ?',
          type: 'BOOLEAN',
          required: true,
        ),
        SurveyQuestion(
          id: 'q2',
          label: 'Estimation du chiffre d\'affaires mensuel (FCFA)',
          type: 'NUMBER',
          required: true,
        ),
        SurveyQuestion(
          id: 'q3',
          label: 'Type de local',
          type: 'SELECT',
          required: true,
          options: [
            'Proprietaire',
            'Locataire',
            'Marche',
            'Ambulant',
            'Domicile',
          ],
        ),
        SurveyQuestion(
          id: 'q4',
          label: 'Nombre d\'employes',
          type: 'NUMBER',
        ),
        SurveyQuestion(
          id: 'q5',
          label: 'Etat de la garantie proposee',
          type: 'SELECT',
          options: [
            'Excellent',
            'Bon',
            'Moyen',
            'Mauvais',
            'Non verifie',
          ],
        ),
        SurveyQuestion(
          id: 'q6',
          label: 'Recommandation de l\'agent',
          type: 'SELECT',
          required: true,
          options: ['Favorable', 'Reserve', 'Defavorable'],
        ),
        SurveyQuestion(
          id: 'q7',
          label: 'Observations',
          type: 'TEXT',
        ),
      ],
    ),
    SurveyTemplate(
      id: 'visite_garantie',
      title: 'Visite de Garantie',
      description: 'Verification des garanties sur le terrain',
      questions: [
        SurveyQuestion(
          id: 'q1',
          label: 'La garantie est-elle toujours en place ?',
          type: 'BOOLEAN',
          required: true,
        ),
        SurveyQuestion(
          id: 'q2',
          label: 'Etat de conservation',
          type: 'RATING',
          required: true,
        ),
        SurveyQuestion(
          id: 'q3',
          label: 'Description de l\'etat',
          type: 'TEXT',
          required: true,
        ),
        SurveyQuestion(
          id: 'q4',
          label: 'Photo de la garantie',
          type: 'PHOTO',
        ),
        SurveyQuestion(
          id: 'q5',
          label: 'Valeur estimee actuelle (FCFA)',
          type: 'NUMBER',
        ),
      ],
    ),
    SurveyTemplate(
      id: 'prospection_zone',
      title: 'Prospection de Zone',
      description: 'Evaluation du potentiel d\'une nouvelle zone',
      questions: [
        SurveyQuestion(
          id: 'q1',
          label: 'Nom de la zone/quartier',
          type: 'TEXT',
          required: true,
        ),
        SurveyQuestion(
          id: 'q2',
          label: 'Nombre approximatif de commerces',
          type: 'NUMBER',
          required: true,
        ),
        SurveyQuestion(
          id: 'q3',
          label: 'Presence de concurrents',
          type: 'BOOLEAN',
        ),
        SurveyQuestion(
          id: 'q4',
          label: 'Noms des concurrents presents',
          type: 'TEXT',
        ),
        SurveyQuestion(
          id: 'q5',
          label: 'Potentiel de la zone',
          type: 'RATING',
          required: true,
        ),
        SurveyQuestion(
          id: 'q6',
          label: 'Activites dominantes',
          type: 'MULTI_SELECT',
          options: [
            'Commerce general',
            'Agriculture',
            'Elevage',
            'Artisanat',
            'Services',
            'Transport',
            'Restauration',
          ],
        ),
        SurveyQuestion(
          id: 'q7',
          label: 'Observations',
          type: 'TEXT',
        ),
      ],
    ),
  ];
}
