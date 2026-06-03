import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hand_signature/signature.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../config/theme.dart';
import '../../db/local_database.dart';
import '../../models/client_local.dart';
import '../../services/location_service.dart';

class ProspectionScreen extends StatefulWidget {
  const ProspectionScreen({super.key});

  @override
  State<ProspectionScreen> createState() => _ProspectionScreenState();
}

class _ProspectionScreenState extends State<ProspectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _idNumberCtrl = TextEditingController();
  final _signatureCtrl = HandSignatureControl();

  final _picker = ImagePicker();

  String? _selectedRegion;
  String? _selectedIdType;
  File? _photoFile;
  File? _idDocPhotoFile;
  bool _saving = false;
  bool _isSigningMode = false;

  static const _regions = [
    'Centre',
    'Littoral',
    'Ouest',
    'Nord-Ouest',
    'Sud-Ouest',
    'Nord',
    'Extreme-Nord',
    'Adamaoua',
    'Est',
    'Sud',
  ];

  static const _idTypes = [
    'CNI',
    'Passeport',
    'Carte de sejour',
    'Recepisse',
  ];

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _addressCtrl.dispose();
    _idNumberCtrl.dispose();
    _signatureCtrl.dispose();
    super.dispose();
  }

  Future<void> _takePhoto({required bool isIdDoc}) async {
    final xFile = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    if (xFile == null) return;

    final appDocDir = await getApplicationDocumentsDirectory();
    final appDir = Directory(p.join(appDocDir.path, 'photos'));
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }

    final uuid = const Uuid().v4();
    final ext = p.extension(xFile.path);
    final destPath = p.join(appDir.path, '$uuid$ext');
    final destFile = await File(xFile.path).copy(destPath);

    setState(() {
      if (isIdDoc) {
        _idDocPhotoFile = destFile;
      } else {
        _photoFile = destFile;
      }
    });
  }

  Future<String?> _saveSignature() async {
    final byteData = await _signatureCtrl.toImage(
      color: Colors.black,
      background: Colors.white,
      fit: true,
    );
    if (byteData == null) return null;

    final pngBytes = byteData.buffer.asUint8List();

    final appDocDir = await getApplicationDocumentsDirectory();
    final appDir = Directory(p.join(appDocDir.path, 'signatures'));
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }

    final uuid = const Uuid().v4();
    final filePath = p.join(appDir.path, '$uuid.png');
    await File(filePath).writeAsBytes(pngBytes);
    return filePath;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_signatureCtrl.isFilled == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La signature du client est obligatoire'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final signaturePath = await _saveSignature();
      final position = await LocationService().getCurrentPosition();

      final client = ClientLocal(
        firstName: _firstNameCtrl.text.trim(),
        lastName: _lastNameCtrl.text.trim(),
        phone: '+237${_phoneCtrl.text.trim()}',
        city: _cityCtrl.text.trim().isNotEmpty ? _cityCtrl.text.trim() : null,
        region: _selectedRegion,
        address: _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : null,
        idDocumentType: _selectedIdType,
        idDocumentNumber: _idNumberCtrl.text.trim().isNotEmpty ? _idNumberCtrl.text.trim() : null,
        photoPath: _photoFile?.path,
        idDocumentPhotoPath: _idDocPhotoFile?.path,
        signaturePath: signaturePath,
        latitude: position?.latitude,
        longitude: position?.longitude,
      );

      final db = LocalDatabase();
      await db.insertClient(client);

      if (mounted) {
        _showSuccess(client);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSuccess(ClientLocal client) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 56),
        title: const Text('Prospect enregistre'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _receiptLine('Nom', client.fullName),
            _receiptLine('Telephone', client.phone),
            if (client.city != null) _receiptLine('Ville', client.city!),
            if (client.idDocumentType != null)
              _receiptLine('Piece', '${client.idDocumentType} - ${client.idDocumentNumber ?? ''}'),
            _receiptLine('Photo', client.photoPath != null ? 'Oui' : 'Non'),
            _receiptLine('Signature', client.signaturePath != null ? 'Oui' : 'Non'),
            if (client.latitude != null && client.longitude != null)
              _receiptLine('GPS', '${client.latitude!.toStringAsFixed(5)}, ${client.longitude!.toStringAsFixed(5)}'),
            _receiptLine('Statut', 'En attente de sync'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _reset();
            },
            child: const Text('Nouveau prospect'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/prospection/list');
            },
            child: const Text('Voir la liste'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Retour accueil'),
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
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  void _reset() {
    setState(() {
      _firstNameCtrl.clear();
      _lastNameCtrl.clear();
      _phoneCtrl.clear();
      _cityCtrl.clear();
      _addressCtrl.clear();
      _idNumberCtrl.clear();
      _selectedRegion = null;
      _selectedIdType = null;
      _photoFile = null;
      _idDocPhotoFile = null;
      _signatureCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau Prospect'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list),
            tooltip: 'Liste des prospects',
            onPressed: () => context.push('/prospection/list'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: _isSigningMode ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // === PHOTO CLIENT ===
              Center(child: _buildPhotoAvatar()),
              const SizedBox(height: 24),

              // === INFORMATIONS PERSONNELLES ===
              _sectionTitle(theme, '1. Informations personnelles'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _lastNameCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Nom *',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Nom requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _firstNameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Prenom *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Prenom requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 9,
                decoration: const InputDecoration(
                  labelText: 'Telephone *',
                  prefixIcon: Icon(Icons.phone),
                  prefixText: '+237 ',
                  counterText: '',
                  hintText: '6XXXXXXXX',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Telephone requis';
                  final cleaned = v.trim().replaceAll(' ', '');
                  if (cleaned.length != 9) return 'Exactement 9 chiffres';
                  if (!RegExp(r'^[62]\d{8}$').hasMatch(cleaned)) {
                    return 'Doit commencer par 6 ou 2';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cityCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Ville',
                  prefixIcon: Icon(Icons.location_city),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedRegion,
                decoration: const InputDecoration(
                  labelText: 'Region',
                  prefixIcon: Icon(Icons.map),
                ),
                items: _regions.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) => setState(() => _selectedRegion = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Adresse / Quartier',
                  prefixIcon: Icon(Icons.home),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              // === PIECE D'IDENTITE ===
              _sectionTitle(theme, '2. Piece d\'identite'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedIdType,
                decoration: const InputDecoration(
                  labelText: 'Type de piece',
                  prefixIcon: Icon(Icons.badge),
                ),
                items: _idTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setState(() => _selectedIdType = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _idNumberCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Numero de la piece',
                  prefixIcon: Icon(Icons.numbers),
                ),
              ),
              const SizedBox(height: 12),
              _buildIdDocPhoto(),
              const SizedBox(height: 24),

              // === SIGNATURE ===
              _sectionTitle(theme, '3. Signature du client *'),
              const SizedBox(height: 12),
              _buildSignaturePad(),
              const SizedBox(height: 24),

              // === BOUTON ENREGISTRER ===
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.person_add),
                  label: Text(_saving ? 'Enregistrement...' : 'Enregistrer le prospect'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildPhotoAvatar() {
    return GestureDetector(
      onTap: () => _takePhoto(isIdDoc: false),
      child: Column(
        children: [
          CircleAvatar(
            radius: 52,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundImage: _photoFile != null ? FileImage(_photoFile!) : null,
            child: _photoFile == null
                ? const Icon(Icons.camera_alt, size: 36, color: AppColors.primary)
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            _photoFile != null ? 'Changer la photo' : 'Prendre une photo',
            style: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildIdDocPhoto() {
    return InkWell(
      onTap: () => _takePhoto(isIdDoc: true),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: _idDocPhotoFile != null ? 180 : 80,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: _idDocPhotoFile != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(_idDocPhotoFile!, fit: BoxFit.cover),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, size: 18, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo, color: AppColors.textSecondary),
                  SizedBox(width: 8),
                  Text(
                    'Photographier la piece d\'identite',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSignaturePad() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        children: [
          Listener(
            onPointerDown: (_) => setState(() => _isSigningMode = true),
            onPointerUp: (_) => setState(() => _isSigningMode = false),
            onPointerCancel: (_) => setState(() => _isSigningMode = false),
            child: SizedBox(
              height: 180,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                child: HandSignature(
                  control: _signatureCtrl,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Signez dans le cadre ci-dessus',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                TextButton.icon(
                  onPressed: () => _signatureCtrl.clear(),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Effacer', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
