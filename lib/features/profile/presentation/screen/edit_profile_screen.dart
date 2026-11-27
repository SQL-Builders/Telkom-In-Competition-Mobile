import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/config/supabase_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _universityController;
  late final TextEditingController _majorController;
  late final TextEditingController _bioController;

  bool _isSaving = false;

  static const _defaultName = 'Mahananta';
  static const _defaultEmail = 'mahasiswa@telkomuniversity.ac.id';
  static const _defaultUniversity = 'Telkom University';
  static const _defaultMajor = 'Software Engineering';
  static const _defaultBio =
      'Product design enthusiast and active competition participant.';

  @override
  void initState() {
    super.initState();
    final user = SupabaseConfig.isInitialized
        ? SupabaseConfig.client.auth.currentUser
        : null;
    final metadata = user?.userMetadata;

    final initialName = (metadata?['full_name'] as String?)?.trim();
    final initialEmail = user?.email?.trim();
    final initialUniversity = (metadata?['university'] as String?)?.trim();
    final initialMajor = (metadata?['major'] as String?)?.trim();
    final initialBio = (metadata?['bio'] as String?)?.trim();

    _nameController = TextEditingController(
      text: initialName?.isNotEmpty == true ? initialName! : _defaultName,
    );
    _emailController = TextEditingController(
      text: initialEmail?.isNotEmpty == true ? initialEmail! : _defaultEmail,
    );
    _universityController = TextEditingController(
      text: initialUniversity?.isNotEmpty == true
          ? initialUniversity!
          : _defaultUniversity,
    );
    _majorController = TextEditingController(
      text: initialMajor?.isNotEmpty == true ? initialMajor! : _defaultMajor,
    );
    _bioController = TextEditingController(
      text: initialBio?.isNotEmpty == true ? initialBio! : _defaultBio,
    );

    _bioController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _universityController.dispose();
    _majorController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      if (SupabaseConfig.hasActiveSession) {
        await SupabaseConfig.client.auth.updateUser(
          UserAttributes(
            data: {
              'full_name': _nameController.text.trim(),
              'university': _universityController.text.trim(),
              'major': _majorController.text.trim(),
              'bio': _bioController.text.trim(),
            },
          ),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update profile. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _onChangePhoto() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Photo upload feature coming soon!')),
    );
  }

  String get _avatarInitial {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) return 'M';
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
              child: InkWell(
                onTap: () => context.pop(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(
                    Icons.chevron_left_rounded,
                    color: Color(0xFF1F242F),
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          centerTitle: true,
          title: const Text(
            'Edit Profile',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F242F),
              letterSpacing: -0.4,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Avatar Photo & Change action
                        _buildPhotoSection(),
                        const SizedBox(height: 28),

                        // Form Fields
                        _buildField(
                          label: 'Full name',
                          controller: _nameController,
                          icon: Icons.person_outline_rounded,
                          validator: (val) => val == null || val.trim().isEmpty
                              ? 'Full name cannot be empty'
                              : null,
                        ),
                        const SizedBox(height: 20),

                        _buildField(
                          label: 'Email address',
                          controller: _emailController,
                          icon: Icons.mail_outline_rounded,
                          readOnly: true,
                          suffixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: Color(0xFF9CA3AF),
                          ),
                          footerNote:
                              'Email changes require account verification and are not available here.',
                        ),
                        const SizedBox(height: 20),

                        _buildField(
                          label: 'University',
                          controller: _universityController,
                          icon: Icons.school_outlined,
                        ),
                        const SizedBox(height: 20),

                        _buildField(
                          label: 'Study program',
                          controller: _majorController,
                          icon: Icons.emoji_events_outlined,
                        ),
                        const SizedBox(height: 20),

                        _buildBioField(),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Sticky Action Buttons
              _buildBottomActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: const Color(0xFFC4102E),
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: Text(
            _avatarInitial,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _onChangePhoto,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'Change photo',
                  style: TextStyle(
                    color: Color(0xFFD6183C),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 6),
                Icon(
                  Icons.edit_outlined,
                  size: 15,
                  color: Color(0xFFD6183C),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'JPG or PNG, maximum 2 MB',
          style: TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool readOnly = false,
    Widget? suffixIcon,
    String? footerNote,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F242F),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          validator: validator,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: readOnly ? const Color(0xFF6B7280) : const Color(0xFF1F242F),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: readOnly ? const Color(0xFFF3F4F6) : Colors.white,
            prefixIcon: Icon(
              icon,
              size: 20,
              color: const Color(0xFF6B7280),
            ),
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: readOnly ? const Color(0xFFE5E7EB) : const Color(0xFFE5E7EB),
                width: 1.0,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD6183C), width: 1.5),
            ),
          ),
        ),
        if (footerNote != null) ...[
          const SizedBox(height: 6),
          Text(
            footerNote,
            style: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBioField() {
    const maxLen = 120;
    final currentLen = _bioController.text.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Text(
              'Short bio',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F242F),
              ),
            ),
            SizedBox(width: 6),
            Text(
              'Optional',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _bioController,
                maxLines: 3,
                maxLength: maxLen,
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                    const SizedBox.shrink(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF1F242F),
                  height: 1.45,
                ),
                decoration: const InputDecoration(
                  hintText: 'Tell us a bit about yourself...',
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14, bottom: 10),
                child: Text(
                  '$currentLen/$maxLen',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF3F4F6), width: 1.0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => context.pop(),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: const BorderSide(color: Color(0xFFE5E7EB), width: 1.2),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F242F),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveChanges,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC4102E),
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save Changes',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
