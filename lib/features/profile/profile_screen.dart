import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/providers/finance_provider.dart';
import '../../core/models/financial_models.dart';


class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isEditing = false;
  String _avatarUrl = '';
  bool _isUploading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage(UserProfile user) async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 500,
        maxHeight: 500,
        imageQuality: 85,
      );
      
      if (image == null) return;
      
      setState(() {
        _isUploading = true;
      });
      
      final repo = ref.read(financeRepositoryProvider);
      final String publicUrl = await repo.uploadAvatar(image.path);
      
      setState(() {
        _avatarUrl = publicUrl;
      });
      
      final updated = user.copyWith(avatarUrl: publicUrl);
      await repo.updateProfile(updated);
      
      // Force Riverpod to refresh auth state
      ref.read(dataRefreshProvider.notifier).triggerRefresh();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile picture uploaded successfully!"), backgroundColor: AppColors.income),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to upload image: $e"), backgroundColor: AppColors.expense),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }


  void _loadUserData(UserProfile user) {
    if (!_isEditing) {
      _nameController.text = user.name ?? '';
      _phoneController.text = user.phone ?? '';
      _avatarUrl = user.avatarUrl ?? '';
    }
  }

  Future<void> _updateProfile(UserProfile user) async {
    final updated = user.copyWith(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      avatarUrl: _avatarUrl.isNotEmpty ? _avatarUrl : null,
    );
    
    await ref.read(financeRepositoryProvider).updateProfile(updated);
    setState(() {
      _isEditing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Profile details updated successfully!"), backgroundColor: AppColors.income),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProfileStream = ref.watch(authStateProvider);
    final themeMode = ref.watch(themeModeProvider);
    final currency = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: userProfileStream.when(
        data: (user) {
          if (user == null) return const Center(child: Text("Unauthorized session"));
          _loadUserData(user);

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 16, bottom: 120.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Text(
                    'Profile & Settings',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // 1. User Header Avatar Info
                  GlassCard(
                    blur: 15,
                    opacity: 0.08,
                    borderRadius: 24,
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            CircleAvatar(
                              radius: 48,
                              backgroundImage: NetworkImage(_avatarUrl.isNotEmpty
                                  ? _avatarUrl
                                  : (user.avatarUrl ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=200')),
                            ),
                            if (_isUploading)
                              Container(
                                width: 96,
                                height: 96,
                                decoration: const BoxDecoration(
                                  color: Colors.black45,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(color: AppColors.primary),
                                ),
                              ),
                            if (_isEditing && !_isUploading)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: () => _showAvatarPickerSheet(context, user),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 16),
                        Text(
                          user.name ?? 'Guest User',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email,
                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: user.role == 'admin' 
                                ? AppColors.income.withOpacity(0.15) 
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: user.role == 'admin' 
                                  ? AppColors.income.withOpacity(0.3) 
                                  : Colors.white12,
                            ),
                          ),
                          child: Text(
                            user.role == 'admin' ? '🛡️ SYSTEM ADMIN' : '👤 STANDARD USER',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: user.role == 'admin' ? AppColors.income : Colors.grey,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Personal Information Fields Card
                  GlassCard(
                    blur: 10,
                    opacity: 0.05,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('PERSONAL DETAILS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                            IconButton(
                              icon: Icon(_isEditing ? Icons.check : Icons.edit, size: 18, color: AppColors.primary),
                              onPressed: () {
                                if (_isEditing) {
                                  _updateProfile(user);
                                } else {
                                  setState(() => _isEditing = true);
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameController,
                          enabled: _isEditing,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          enabled: _isEditing,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 3. Application Preferences Toggle Box
                  GlassCard(
                    blur: 10,
                    opacity: 0.05,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('PREFERENCES & SYSTEM', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 16),
                        
                        // Dark Theme Mode Switcher
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined, size: 20),
                                const SizedBox(width: 12),
                                const Text('Dark Mode Aesthetics', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            Switch(
                              value: themeMode == ThemeMode.dark,
                              activeColor: AppColors.primary,
                              onChanged: (_) {
                                ref.read(themeModeProvider.notifier).toggleTheme();
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 24, thickness: 0.5),

                        // Currency Selector Box
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.monetization_on_outlined, size: 20),
                                SizedBox(width: 12),
                                Text('App Currency Symbol', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            DropdownButton<String>(
                              value: currency,
                              items: ['\$', '€', '₹', '£', '¥']
                                  .map((e) => DropdownMenuItem(
                                        value: e,
                                        child: Text(e, style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  ref.read(currencyProvider.notifier).setCurrency(val);
                                  ref.read(dataRefreshProvider.notifier).triggerRefresh();
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 4. Reset & Logout buttons
                  AnimatedButton(
                    onTap: () async {
                      await ref.read(financeRepositoryProvider).logout();
                    },
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.expense.withOpacity(0.4)),
                      ),
                      child: const Center(
                        child: Text(
                          'Sign Out securely',
                          style: TextStyle(
                            color: AppColors.expense,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Load error: ${err.toString()}")),
      ),
    );
  }

  void _showAvatarPickerSheet(BuildContext context, UserProfile user) {
    final customUrlController = TextEditingController(text: _avatarUrl);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final presetAvatars = [
      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&q=80&w=200',
      'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&q=80&w=200',
      'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?auto=format&fit=crop&q=80&w=200',
      'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?auto=format&fit=crop&q=80&w=200',
      'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=200',
      'https://images.unsplash.com/photo-1628157582853-a796fa650a6a?auto=format&fit=crop&q=80&w=200',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => GlassCard(
          blur: 20,
          opacity: 0.16,
          borderRadius: 28,
          padding: EdgeInsets.only(
            top: 20,
            left: 24,
            right: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Choose Profile Picture',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              
              // Device photo picker button
              AnimatedButton(
                onTap: () {
                  Navigator.pop(context);
                  _pickAndUploadImage(user);
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppColors.premiumGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.photo_library_outlined, color: Colors.white, size: 20),
                      SizedBox(width: 12),
                      Text(
                        'Upload Image from Device',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 20),

              const Text(
                'PRESETS',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: presetAvatars.length,
                itemBuilder: (context, index) {
                  final url = presetAvatars[index];
                  final isSelected = _avatarUrl == url;

                  return GestureDetector(
                    onTap: () {
                      setSheetState(() {
                        customUrlController.text = url;
                      });
                      setState(() {
                        _avatarUrl = url;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppColors.primary : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: CircleAvatar(
                        backgroundImage: NetworkImage(url),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              const Text(
                'CUSTOM IMAGE URL',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: customUrlController,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  hintText: 'Paste custom picture URL here...',
                  prefixIcon: const Icon(Icons.link),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (val) {
                  setState(() {
                    _avatarUrl = val.trim();
                  });
                },
              ),
              const SizedBox(height: 24),
              AnimatedButton(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Text(
                      'Done',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}
