// lib/screens/create_group_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class CreateGroupScreen extends StatefulWidget {
  final UserModel currentUser;

  const CreateGroupScreen({super.key, required this.currentUser});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _firestoreService = SyncService();

  GroupCategory _selectedCategory = GroupCategory.other;
  final List<GroupMember> _members = [];
  bool _isLoading = false;
  bool _searchingUser = false;

  @override
  void initState() {
    super.initState();
    // Add current user as default member
    _members.add(GroupMember(
      uid: widget.currentUser.uid,
      name: widget.currentUser.name,
      email: widget.currentUser.email,
    ));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _addMemberByEmail() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    if (email.isEmpty) return;

    if (_members.any((m) => m.email == email)) {
      showSnackBar(context, 'Member already added', isError: true);
      return;
    }

    setState(() => _searchingUser = true);

    try {
      final user = await _firestoreService.findUserByEmail(email);
      if (user != null) {
        setState(() {
          _members.add(GroupMember(
            uid: user.uid,
            name: user.name,
            email: user.email,
          ));
          _emailCtrl.clear();
        });
        showSnackBar(context, '${user.name} added!');
      } else {
        // Add as non-registered member
        showDialog(
          context: context,
          builder: (ctx) => _AddExternalMemberDialog(
            email: email,
            onAdd: (name) {
              setState(() {
                _members.add(GroupMember(
                  uid: 'external_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  email: email,
                ));
                _emailCtrl.clear();
              });
              Navigator.pop(ctx);
            },
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _searchingUser = false);
    }
  }

  Future<void> _createGroup() async {
    if (!_formKey.currentState!.validate()) return;
    if (_members.length < 2) {
      showSnackBar(context, 'Add at least one more member', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _firestoreService.createGroup(
        name: _nameCtrl.text.trim(),
        createdByUid: widget.currentUser.uid,
        members: _members,
        category: _selectedCategory,
      );

      if (mounted) {
        Navigator.pop(context);
        showSnackBar(context, 'Group "${_nameCtrl.text.trim()}" created!');
      }
    } catch (e) {
      if (mounted) showSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgDark : AppTheme.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('New Group'),
        leading: IconButton(
          icon: Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Group Name ────────────────────────────────────
                Text(
                  'Group Name',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                    fontSize: 13,
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                AppTextField(
                  label: 'e.g. Goa Trip, Room Rent',
                  controller: _nameCtrl,
                  prefixIcon: Icon(Icons.group_rounded,
                      color: AppTheme.textMuted, size: 20),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Name is required';
                    return null;
                  },
                ).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: 28),

                // ─── Category ──────────────────────────────────────
                Text(
                  'Category',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                    fontSize: 13,
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                _CategoryPicker(
                  selected: _selectedCategory,
                  onSelect: (c) => setState(() => _selectedCategory = c),
                ).animate().fadeIn(delay: 150.ms),

                const SizedBox(height: 28),

                // ─── Add Members ───────────────────────────────────
                Text(
                  'Add Members',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                    fontSize: 13,
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Search by email',
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _addMemberByEmail(),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: AppTheme.textMuted, size: 20),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _searchingUser ? null : _addMemberByEmail,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: _searchingUser
                            ? Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : Icon(Icons.add_rounded,
                                color: Colors.white),
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 200.ms),

                const SizedBox(height: 20),

                // ─── Members List ──────────────────────────────────
                ..._members.asMap().entries.map((entry) {
                  final i = entry.key;
                  final member = entry.value;
                  final isCurrentUser = member.uid == widget.currentUser.uid;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgCardLight : AppTheme.bgCardLightMode,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isCurrentUser
                            ? AppTheme.primary.withOpacity(0.3)
                            : AppTheme.divider,
                      ),
                    ),
                    child: Row(
                      children: [
                        AvatarWidget(initials: member.initials, size: 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.name,
                                style: TextStyle(
                                  color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Sora',
                                ),
                              ),
                              Text(
                                member.email,
                                style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                  fontFamily: 'Sora',
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isCurrentUser)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'You',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Sora',
                              ),
                            ),
                          )
                        else
                          IconButton(
                            icon: Icon(Icons.remove_circle_outline_rounded,
                                color: AppTheme.danger, size: 20),
                            onPressed: () =>
                                setState(() => _members.removeAt(i)),
                          ),
                      ],
                    ),
                  ).animate().fadeIn(delay: (i * 60).ms).slideX(begin: 0.1);
                }),

                const SizedBox(height: 32),

                // ─── Create Button ─────────────────────────────────
                GradientButton(
                  text: 'Create Group',
                  onPressed: _createGroup,
                  isLoading: _isLoading,
                  icon: Icons.group_add_rounded,
                ).animate().fadeIn(delay: 400.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  final GroupCategory selected;
  final void Function(GroupCategory) onSelect;

  const _CategoryPicker({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: GroupCategory.values.map((category) {
        final isSelected = selected == category;
        return GestureDetector(
          onTap: () => onSelect(category),
          child: AnimatedContainer(
            duration: 200.ms,
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.primary.withOpacity(0.2)
                  : AppTheme.bgCardLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? AppTheme.primary
                    : AppTheme.divider,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(category.emoji,
                    style: TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  category.label,
                  style: TextStyle(
                    color: isSelected
                        ? AppTheme.primary
                        : AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    fontFamily: 'Sora',
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AddExternalMemberDialog extends StatelessWidget {
  final String email;
  final void Function(String name) onAdd;

  const _AddExternalMemberDialog(
      {required this.email, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final nameCtrl = TextEditingController();
    return AlertDialog(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgCard : AppTheme.bgCardWhite,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Add Member',
          style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
              fontFamily: 'Sora',
              fontWeight: FontWeight.w700)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'No account found for $email.\nEnter their name to add them.',
            style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight, fontFamily: 'Sora'),
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Their Name',
            controller: nameCtrl,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel',
              style: TextStyle(color: AppTheme.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () {
            if (nameCtrl.text.trim().isNotEmpty) {
              onAdd(nameCtrl.text.trim());
            }
          },
          child: Text('Add'),
        ),
      ],
    );
  }
}
