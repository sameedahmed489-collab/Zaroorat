import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app_colors.dart';
import '../../database/firebase_service.dart';
import '../../providers/auth_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../widgets/translated_text.dart';
import '../utils/responsive.dart';
import 'package:go_router/go_router.dart';
import '../../providers/favorites_provider.dart';
import 'favorites_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final bool isUrdu;
  const ProfileScreen({super.key, this.isUrdu = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _bookingCount = 0;
  bool _isEditing = false;
  bool _isSaving = false;

  final _nameCtrl = TextEditingController(text: 'Sameed Ahmed');
  final _phoneCtrl = TextEditingController(text: '+92 300 1234567');
  final _emailCtrl = TextEditingController(text: 'sameed@zaroorat.pk');
  final _locationCtrl = TextEditingController(text: 'Karachi, Pakistan');

  Uint8List? _profileImageBytes;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _profileImageBytes = bytes;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: TranslatedText('Profile picture updated!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _pickImageFromCamera() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _profileImageBytes = bytes;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: TranslatedText('Profile picture updated!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.accent),
              title: const TranslatedText('Select from Gallery', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.accent),
              title: const TranslatedText('Take a Photo', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _pickImageFromCamera();
              },
            ),
            if (_profileImageBytes != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const TranslatedText('Remove Photo', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _profileImageBytes = null);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: TranslatedText('Profile picture removed!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = ref.read(currentUserProvider);
    final userId = user?.uid ?? 'local_guest';
    try {
      final count = await FirebaseService.userBookingCount(userId);
      final profile = userId != 'local_guest'
          ? await FirebaseService.getUserProfile(userId)
          : null;
      
      if (mounted) {
        setState(() {
          _bookingCount = 4 + count;
          if (profile != null) {
            _nameCtrl.text = profile['name'] ?? _nameCtrl.text;
            _phoneCtrl.text = profile['phone'] ?? _phoneCtrl.text;
            _emailCtrl.text = profile['email'] ?? _emailCtrl.text;
            _locationCtrl.text = profile['location'] ?? _locationCtrl.text;
          } else {
            _nameCtrl.text = 'Sameed Ahmed';
            _phoneCtrl.text = '+92 300 1234567';
            _emailCtrl.text = 'sameed@zaroorat.pk';
            _locationCtrl.text = 'Karachi, Pakistan';
          }
        });
      }
    } catch (e) {
      debugPrint('Profile load error: $e');
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    final user = ref.read(currentUserProvider);
    final userId = user?.uid ?? 'local_guest';

    await FirebaseService.saveUserProfile(userId, {
      'name': _nameCtrl.text,
      'phone': _phoneCtrl.text,
      'email': _emailCtrl.text,
      'location': _locationCtrl.text,
    });

    if (mounted) {
      setState(() {
        _isSaving = false;
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TranslatedText('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final userId = user?.uid ?? 'local_guest';

    ref.listen(currentUserProvider, (previous, next) {
      if (next?.uid != previous?.uid) {
        _loadData();
      }
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF131313) : AppColors.background;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : AppColors.surface;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondaryColor = isDark ? Colors.white70 : AppColors.textSecondary;
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05);

    return Scaffold(
      backgroundColor: bgColor,
      floatingActionButton: FloatingActionButton(
        onPressed: _isEditing ? (_isSaving ? null : _saveProfile) : () => setState(() => _isEditing = true),
        backgroundColor: AppColors.accent,
        child: _isSaving 
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          : Icon(_isEditing ? Icons.check : Icons.edit),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 100, // Safe padding above bottom bar
        ),
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: bgColor,
                border: Border(
                  bottom: BorderSide(
                    color: isDark ? Colors.white10 : Colors.black12,
                    width: 1,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit, color: textColor),
                        onPressed: () {
                          setState(() {
                            _isEditing = !_isEditing;
                          });
                        },
                      ),
                    ],
                  ),
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: (Responsive.width(context) * 0.12).clamp(30.0, 60.0),
                        backgroundColor: AppColors.accent,
                        backgroundImage: _profileImageBytes != null
                          ? MemoryImage(_profileImageBytes!)
                          : null,
                        child: _profileImageBytes == null
                          ? Text(
                              _nameCtrl.text.isNotEmpty ? _nameCtrl.text.substring(0, 1).toUpperCase() : 'S',
                              style: TextStyle(
                                color: isDark ? Colors.white : AppColors.textOnDark,
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _showPhotoOptions,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.camera_alt,
                              color: isDark ? Colors.black : Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!_isEditing) ...[
                    Text(
                      _nameCtrl.text,
                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 24),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _phoneCtrl.text,
                      style: TextStyle(color: textSecondaryColor, fontSize: 14),
                    ),
                  ] else ...[
                    const TranslatedText(
                      'Editing Mode',
                      style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                    ),
                  ],
                ],
              ),
            ),
            
            // Stats card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: borderColor,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: FirebaseService.streamUserBookings(userId),
                    builder: (context, snapshot) {
                      final realBookings = snapshot.data ?? [];
                      int count;
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        count = _bookingCount == 0 ? 4 : _bookingCount;
                      } else {
                        count = 4 + realBookings.length;
                      }
                      return _StatItem(value: '$count', label: 'Bookings');
                    },
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => FavoritesScreen(isUrdu: widget.isUrdu)),
                      );
                    },
                    child: Consumer(
                      builder: (context, ref, child) {
                        final favs = ref.watch(favoritesProvider);
                        final totalFavs = favs.favoriteWorkers.length + favs.favoriteServices.length;
                        return Container(
                          color: Colors.transparent, // Ensures the entire area is tappable
                          child: _StatItem(value: '$totalFavs', label: 'Favorites'),
                        );
                      },
                    ),
                  ),
                  const _StatItem(value: '2y', label: 'Member'),
                ],
              ),
            ),

            // Editable Fields
            _SectionCard(
              title: 'Personal Information',
              children: [
                _EditableTile(
                  icon: Icons.person_outline,
                  label: 'Full Name',
                  controller: _nameCtrl,
                  isEditing: _isEditing,
                ),
                _EditableTile(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  controller: _phoneCtrl,
                  isEditing: _isEditing,
                ),
                _EditableTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  controller: _emailCtrl,
                  isEditing: _isEditing,
                ),
                _EditableTile(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  controller: _locationCtrl,
                  isEditing: _isEditing,
                ),
              ],
            ),

            if (_isEditing)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save),
                    label: const TranslatedText('Save Profile'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _saveProfile,
                  ),
                ),
              ),



            // Help & Support
            _SectionCard(
              title: 'Support',
              children: [
                _Tile(
                  icon: Icons.help_outline, 
                  label: 'Help & Support',
                  onTap: () => _showSupportDialog(context),
                ),
                _Tile(
                  icon: Icons.privacy_tip_outlined, 
                  label: 'Privacy Policy',
                  onTap: () => _showPrivacyDialog(context),
                ),
                _Tile(
                  icon: Icons.info_outline, 
                  label: 'About Zaroorat',
                  onTap: () => _showAboutDialog(context),
                ),
              ],
            ),

            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () async {
                    await ref.read(authServiceProvider).signOut();
                    if (context.mounted) {
                      context.go('/login');
                    }
                  },
                  icon: const Icon(Icons.logout, color: AppColors.error),
                  label: const TranslatedText('Logout', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.error)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _showSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const TranslatedText('Help & Support'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _faqItem('How do I book a service?', 'Search for service, select provider, confirm booking.'),
              _faqItem('How do I cancel a booking?', 'Go to bookings, tap booking, tap cancel.'),
              _faqItem('How do I contact provider?', 'Go to messages tab and chat directly.'),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const TranslatedText('Close'))],
      ),
    );
  }

  Widget _faqItem(String q, String a) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TranslatedText(q, style: TextStyle(fontWeight: FontWeight.bold, fontSize: Responsive.fontSize(context, 14))),
        const SizedBox(height: 4),
        TranslatedText(a, style: TextStyle(fontSize: Responsive.fontSize(context, 13), color: AppColors.textSecondary)),
      ],
    ),
  );

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const TranslatedText('Privacy Policy'),
        content: const TranslatedText('Zaroorat respects your privacy. We collect only necessary data for booking services. Your data is never sold to third parties.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const TranslatedText('Close'))],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const TranslatedText('About Zaroorat'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Version: 1.0.0', style: TextStyle(fontWeight: FontWeight.bold)), // Numbers shouldn't be translated
            SizedBox(height: 8),
            TranslatedText('Made in Pakistan 🇵🇰\nBuilt for AI Seekho Hackathon 2024\nTeam: Zaroorat AI', textAlign: TextAlign.center),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const TranslatedText('Close'))],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value, label;
  const _StatItem({required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: Responsive.fontSize(context, 24), color: AppColors.accent)),
        const SizedBox(height: 4),
        TranslatedText(label, style: TextStyle(color: isDark ? Colors.white70 : AppColors.textSecondary, fontSize: Responsive.fontSize(context, 12))),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.children});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
          child: TranslatedText(title, style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: Responsive.fontSize(context, 13))),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : AppColors.surface, // Dynamic card background
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.1 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _EditableTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextEditingController controller;
  final bool isEditing;
  const _EditableTile({required this.icon, required this.label, required this.controller, required this.isEditing});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TranslatedText(label, style: TextStyle(fontSize: Responsive.fontSize(context, 11), color: isDark ? const Color(0xFFA0A0A0) : AppColors.textSecondary)),
                if (isEditing)
                  TextField(
                    controller: controller,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary),
                    decoration: const InputDecoration(isDense: true, border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: 4)),
                  )
                else
                  Text(controller.text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}



class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Tile({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: Icon(icon, color: AppColors.accent, size: 20),
      title: TranslatedText(label, style: TextStyle(fontSize: Responsive.fontSize(context, 14), fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppColors.textPrimary)),
      trailing: Icon(Icons.chevron_right, size: 20, color: isDark ? Colors.white60 : AppColors.textSecondary),
      onTap: onTap,
    );
  }
}
