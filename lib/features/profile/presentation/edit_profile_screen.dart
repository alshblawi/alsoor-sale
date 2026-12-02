import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../account/presentation/menu_page.dart';
import '../../auth/domain/auth_failure.dart';
import '../../auth/domain/auth_input.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_messages.dart';
import '../../../shared/widgets/app_field.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SignedInGate(
      title: l10n.profileEdit,
      message: l10n.profileGuestSubtitle,
      icon: Icons.person_outline_rounded,
      child: const _EditProfileForm(),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm();

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  var _ready = false;
  var _saving = false;
  String? _nameError;
  String? _bioError;
  String? _formError;
  Uint8List? _avatarBytes;
  String? _avatarMime;
  String? _avatarUrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = AppScope.of(context).authController.profile;
    if (profile == null || _ready) return;
    _name.text = profile.displayName;
    _bio.text = profile.bio;
    _avatarUrl = profile.avatarUrl;
    _ready = true;
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 2 * 1024 * 1024) {
        setState(() => _formError = context.l10n.profilePhotoTooLarge);
        return;
      }
      setState(() {
        _avatarBytes = bytes;
        _avatarMime = file.mimeType;
        _formError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _formError = context.l10n.profileEditFailed);
    }
  }

  Future<void> _removePhoto() async {
    final l10n = context.l10n;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.removeProfilePhoto),
        content: Text(l10n.removeProfilePhotoBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.browseCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.removeProfilePhoto),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    final profile = AppScope.of(context).authController.profile;
    if (profile == null) return;
    setState(() => _saving = true);
    try {
      await AppScope.of(context).authController.updateOwnProfile(
        displayName: profile.displayName,
        bio: profile.bio,
        clearAvatar: true,
      );
      if (!mounted) return;
      setState(() {
        _avatarBytes = null;
        _avatarMime = null;
        _avatarUrl = null;
        _saving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.authFailureMessage(AuthFailure.from(error)),
          ),
        ),
      );
    }
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final nameIssue = AuthInput.fullName(_name.text);
    final bioTooLong =
        _bio.text.trim().runes.length > ProfileUpdate.maxBioLength;
    setState(() {
      _nameError = nameIssue == null ? null : l10n.authInputMessage(nameIssue);
      _bioError = bioTooLong ? l10n.profileBioTooLong : null;
      _formError = null;
    });
    if (nameIssue != null || bioTooLong) return;
    if (_avatarBytes != null && _avatarBytes!.length > 2 * 1024 * 1024) {
      setState(() => _formError = l10n.profilePhotoTooLarge);
      return;
    }
    setState(() => _saving = true);
    try {
      await AppScope.of(context).authController.updateOwnProfile(
        displayName: _name.text,
        bio: _bio.text,
        avatarBytes: _avatarBytes,
        avatarMimeType: _avatarMime,
      );
      if (!mounted) return;
      context.pop(true);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = l10n.authFailureMessage(error);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = l10n.profileEditFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = AppScope.of(context).authController.profile;
    if (profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(l10n.authProfileUnavailable, textAlign: TextAlign.center),
        ),
      );
    }
    final palette = context.palette;
    final preview = _avatarBytes;
    return ListView(
      padding: context.contentPadding.copyWith(
        top: AppSpacing.md,
        bottom: AppSpacing.xl,
      ),
      children: [
        Center(
          child: Column(
            children: [
              Material(
                color: palette.silver50,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const Key('edit-profile-photo'),
                  onTap: _saving ? null : _pickPhoto,
                  child: SizedBox(
                    width: 88,
                    height: 88,
                    child: preview != null
                        ? Image.memory(preview, fit: BoxFit.cover)
                        : _avatarUrl == null
                        ? Icon(
                            Icons.photo_camera_outlined,
                            color: palette.textSecondary,
                          )
                        : Image.network(
                            _avatarUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.photo_camera_outlined,
                              color: palette.textSecondary,
                            ),
                          ),
                  ),
                ),
              ),
              TextButton(
                onPressed: _saving ? null : _pickPhoto,
                child: Text(l10n.profilePhoto),
              ),
              if (profile.avatarPath != null || _avatarBytes != null)
                TextButton(
                  key: const Key('remove-profile-photo'),
                  onPressed: _saving ? null : _removePhoto,
                  child: Text(l10n.removeProfilePhoto),
                ),
            ],
          ),
        ),
        TextField(
          key: const Key('edit-profile-name'),
          controller: _name,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          decoration: appFieldDecoration(
            context,
            labelText: l10n.authFullName,
          ).copyWith(errorText: _nameError),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('edit-profile-bio'),
          controller: _bio,
          minLines: 3,
          maxLines: 5,
          decoration: appFieldDecoration(
            context,
            labelText: l10n.profileBio,
            helperText: l10n.fieldOptional,
          ).copyWith(errorText: _bioError),
        ),
        if (_formError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _formError!,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: palette.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          key: const Key('edit-profile-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.profileSave),
        ),
      ],
    );
  }
}
