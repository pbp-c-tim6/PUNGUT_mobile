import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/config.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../../activity/models.dart';
import '../../events/models.dart';
import '../../gamification/admin_dashboard_page.dart';
import '../../gamification/dashboard_page.dart';
import '../../gamification/models.dart';
import '../services/accounts_service.dart';
import 'edit_profile_page.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'settings_page.dart';

void openUserProfile(BuildContext context, int userId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: ProfilePage(userId: userId),
      ),
    ),
  );
}

/// Modul 1 - Authentication & User Profile (PIC: Faaiz Abdallah Dhewanto).
/// API: /api/accounts/ (login/logout bersama ada di /api/auth/)
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.onNavigate, this.userId});

  final ValueChanged<int>? onNavigate;
  final int? userId;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _sections = ['Aktivitas', 'Event', 'Lencana', 'Tentang'];
  int _selectedSection = 0;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _profilePreview;
  int? _profileUserId;
  bool _privateProfileRestricted = false;
  bool _followActionLoading = false;
  List<ActivityItem>? _activities;
  List<CleanupEvent>? _userEvents;
  BadgeOverview? _badges;
  bool _profileLoading = false;
  bool _activitiesLoading = false;
  bool _eventsLoading = false;
  bool _badgesLoading = false;
  String? _profileError;
  String? _activitiesError;
  String? _eventsError;
  String? _badgesError;
  final _imagePicker = ImagePicker();
  Uint8List? _bannerBytes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = widget.userId ?? context.watch<Session>().user?.id;
    if (userId != _profileUserId) {
      _profileUserId = userId;
      _profile = null;
      _profilePreview = null;
      _privateProfileRestricted = false;
      _followActionLoading = false;
      _profileLoading = userId != null;
      _profileError = null;
      _activities = null;
      _userEvents = null;
      _badges = null;
      _activitiesError = null;
      _eventsError = null;
      _badgesError = null;
      if (userId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _loadProfile(userId).then((_) {
            if (!mounted || _privateProfileRestricted) return;
            if (_selectedSection == 1) _loadEvents(userId);
            if (_selectedSection == 2) _loadBadges(userId);
          });
        });
      }
    }
  }

  Future<void> _loadProfile(int userId) async {
    final session = context.read<Session>();
    final isOwnProfile = session.user?.id == userId;
    if (mounted) {
      setState(() {
        _profileLoading = true;
        _profileError = null;
        if (!isOwnProfile) {
          _profile = null;
          _profilePreview = null;
          _privateProfileRestricted = false;
          _activities = null;
          _userEvents = null;
          _badges = null;
          _activitiesError = null;
          _eventsError = null;
          _badgesError = null;
        } else {
          _profilePreview = null;
          _privateProfileRestricted = false;
        }
      });
    }
    try {
      final service = AccountsService(session.api);
      if (!isOwnProfile) {
        final preview = await service.getProfilePreview(userId);
        if (!mounted || _profileUserId != userId) return;
        final isPrivate = preview['is_private'] as bool? ?? false;
        final isFollowing = preview['is_following'] as bool? ?? false;
        setState(() {
          _profilePreview = preview;
          _privateProfileRestricted = isPrivate && !isFollowing;
        });
        if (isPrivate && !isFollowing) {
          setState(() => _profileLoading = false);
          return;
        }
      }

      final profile = await service.getProfile(userId);
      if (!mounted || _profileUserId != userId) return;
      setState(() {
        _profile = profile;
        _profileLoading = false;
        _profileError = null;
      });
      if (session.user?.id == userId) {
        final name = (profile['display_name'] as String?)?.trim();
        await session.updateCurrentUser(
          displayName: (name != null && name.isNotEmpty)
              ? name
              : (session.user?.displayName ?? ''),
          profilePictureUrl: (profile['profile_picture_url'] as String?) ?? '',
        );
      }
      await _loadActivities(userId);
    } on ApiException catch (e) {
      if (!mounted || _profileUserId != userId) return;
      setState(() {
        _profileLoading = false;
        if (_profile == null) _profileError = e.message;
      });
    }
  }

  Future<void> _refreshProfile(int userId) async {
    await _loadProfile(userId);
    if (!mounted || _privateProfileRestricted) return;
    if (_selectedSection == 1) await _loadEvents(userId);
    if (_selectedSection == 2) await _loadBadges(userId);
  }

  Future<void> _followPrivateProfile(int userId) async {
    final session = context.read<Session>();
    if (session.user == null) {
      final loggedIn = await Navigator.of(context)
          .push<bool>(MaterialPageRoute(builder: (_) => const LoginPage()));
      if (loggedIn == true && mounted) await _loadProfile(userId);
      return;
    }

    setState(() => _followActionLoading = true);
    try {
      await AccountsService(session.api).toggleFollow(userId);
      if (mounted) await _loadProfile(userId);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _followActionLoading = false);
    }
  }

  static const _defaultBannerUrl =
      'https://images.unsplash.com/photo-1559027615-cd4628902d4a?auto=format&fit=crop&w=1600&q=80';

  Widget _buildDefaultBanner() {
    final fallback = Container(
      color: PungutColors.deepGreen,
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_outlined,
        color: Colors.white70,
        size: 48,
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          _defaultBannerUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xB31D4223), Color(0x474B774A)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBannerImage({String? bannerUrl, Uint8List? localBytes}) {
    if (localBytes != null) {
      return Image.memory(localBytes, fit: BoxFit.cover);
    }
    final trimmed = bannerUrl?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return Image.network(
        AppConfig.absoluteUrl(trimmed),
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: PungutColors.softGreen,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: PungutColors.green,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _buildDefaultBanner(),
      );
    }
    return _buildDefaultBanner();
  }

  Future<void> _showBannerEditor() async {
    final userId = _profileUserId;
    if (userId == null) return;
    final currentBannerUrl = (_profile?['banner_url'] as String?)?.trim();
    Uint8List? selectedBytes;
    String? selectedFilename;
    String? error;
    var picking = false;
    var saving = false;
    final didUpdate = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (modalContext) => StatefulBuilder(
        builder: (modalContext, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              20 + MediaQuery.viewInsetsOf(modalContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ubah banner profil',
                  style: Theme.of(modalContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 170,
                    child: _buildBannerImage(
                      bannerUrl: currentBannerUrl,
                      localBytes: selectedBytes ?? _bannerBytes,
                    ),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(modalContext).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: picking || saving
                      ? null
                      : () async {
                          setModalState(() {
                            picking = true;
                            error = null;
                          });
                          try {
                            final file = await _imagePicker.pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 2000,
                              imageQuality: 85,
                            );
                            if (file != null) {
                              final bytes = await file.readAsBytes();
                              if (bytes.length > 5 * 1024 * 1024) {
                                error = 'Ukuran gambar maksimal 5 MB.';
                              } else {
                                selectedBytes = bytes;
                                selectedFilename = file.name.isNotEmpty
                                    ? file.name
                                    : 'banner.jpg';
                              }
                            }
                          } on Exception catch (exception) {
                            error = 'Gambar tidak dapat dipilih: $exception';
                          } finally {
                            setModalState(() => picking = false);
                          }
                        },
                  icon: picking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.photo_library_outlined),
                  label: Text(
                    picking ? 'Memilih gambar...' : 'Pilih foto dari galeri',
                  ),
                ),
                if (currentBannerUrl != null &&
                    currentBannerUrl.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: saving || picking
                        ? null
                        : () async {
                            setModalState(() {
                              saving = true;
                              error = null;
                            });
                            try {
                              await AccountsService(
                                context.read<Session>().api,
                              ).updateProfile(
                                    userId,
                                    fields: const {'use_default_banner': true},
                                  );
                              if (modalContext.mounted) {
                                Navigator.of(modalContext).pop(true);
                              }
                            } on ApiException catch (e) {
                              setModalState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          },
                    child: const Text('Gunakan banner default'),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: saving
                            ? null
                            : () => Navigator.of(modalContext).pop(),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: selectedBytes == null || saving
                            ? null
                            : () async {
                                setModalState(() {
                                  saving = true;
                                  error = null;
                                });
                                try {
                                  await AccountsService(
                                    context.read<Session>().api,
                                  ).updateProfile(
                                    userId,
                                    fields: const {},
                                    bannerBytes: selectedBytes,
                                    bannerFilename:
                                        selectedFilename ?? 'banner.jpg',
                                  );
                                  if (modalContext.mounted) {
                                    Navigator.of(modalContext).pop(true);
                                  }
                                } on ApiException catch (e) {
                                  setModalState(() {
                                    error = e.message;
                                    saving = false;
                                  });
                                }
                              },
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Terapkan banner'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (didUpdate == true && mounted) {
      setState(() => _bannerBytes = null);
      await _loadProfile(userId);
    }
  }

  Future<void> _loadActivities(int userId) async {
    setState(() {
      _activitiesLoading = true;
      _activitiesError = null;
    });
    try {
      final session = context.read<Session>();
      final rows = await AccountsService(session.api).getUserActivities(userId);
      if (!mounted || _profileUserId != userId) return;
      setState(() {
        _activities = [for (final row in rows) ActivityItem.fromJson(row)];
      });
    } on ApiException catch (error) {
      if (mounted && _profileUserId == userId) {
        setState(() => _activitiesError = error.message);
      }
    } on FormatException {
      if (mounted && _profileUserId == userId) {
        setState(() => _activitiesError = 'Format data aktivitas tidak valid.');
      }
    } on TypeError {
      if (mounted && _profileUserId == userId) {
        setState(() => _activitiesError = 'Format data aktivitas tidak valid.');
      }
    } finally {
      if (mounted && _profileUserId == userId) {
        setState(() => _activitiesLoading = false);
      }
    }
  }

  Future<void> _loadEvents(int userId) async {
    setState(() {
      _eventsLoading = true;
      _eventsError = null;
    });
    try {
      final session = context.read<Session>();
      final rows = await AccountsService(session.api).getUserEvents(userId);
      if (!mounted || _profileUserId != userId) return;
      setState(() {
        _userEvents = [for (final row in rows) CleanupEvent.fromJson(row)];
      });
    } on ApiException catch (error) {
      if (mounted && _profileUserId == userId) {
        setState(() => _eventsError = error.message);
      }
    } on FormatException {
      if (mounted && _profileUserId == userId) {
        setState(() => _eventsError = 'Format data event tidak valid.');
      }
    } on TypeError {
      if (mounted && _profileUserId == userId) {
        setState(() => _eventsError = 'Format data event tidak valid.');
      }
    } finally {
      if (mounted && _profileUserId == userId) {
        setState(() => _eventsLoading = false);
      }
    }
  }

  Future<void> _loadBadges(int userId) async {
    setState(() {
      _badgesLoading = true;
      _badgesError = null;
    });
    try {
      final session = context.read<Session>();
      final response = await AccountsService(session.api).getUserBadges(userId);
      final badges = BadgeOverview.fromJson(response);
      if (!mounted || _profileUserId != userId) return;
      setState(() => _badges = badges);
    } on ApiException catch (error) {
      if (mounted && _profileUserId == userId) {
        setState(() => _badgesError = error.message);
      }
    } on FormatException {
      if (mounted && _profileUserId == userId) {
        setState(() => _badgesError = 'Format data lencana tidak valid.');
      }
    } on TypeError {
      if (mounted && _profileUserId == userId) {
        setState(() => _badgesError = 'Format data lencana tidak valid.');
      }
    } finally {
      if (mounted && _profileUserId == userId) {
        setState(() => _badgesLoading = false);
      }
    }
  }

  void _selectSection(int index, int userId) {
    if (_privateProfileRestricted) return;
    setState(() => _selectedSection = index);
    if (index == 0 && _activities == null && !_activitiesLoading) {
      _loadActivities(userId);
    } else if (index == 1 && _userEvents == null && !_eventsLoading) {
      _loadEvents(userId);
    } else if (index == 2 && _badges == null && !_badgesLoading) {
      _loadBadges(userId);
    }
  }

  Future<void> _showFollowerDetails() async {
    if (_privateProfileRestricted) return;
    final profile = _profile ?? const <String, dynamic>{};
    final userId = _profileUserId;
    if (userId == null) return;
    final followersFuture = AccountsService(context.read<Session>().api)
        .getFollowers(userId);
    final following = profile['following_count'] as int? ?? 0;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: followersFuture,
          builder: (context, snapshot) => Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pengikut', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                _FollowerCountRow(
                  label: 'Pengikut',
                  count: snapshot.hasData
                      ? snapshot.data!.length
                      : profile['follower_count'] as int? ?? 0,
                ),
                const SizedBox(height: 8),
                _FollowerCountRow(label: 'Mengikuti', count: following),
                const SizedBox(height: 12),
                Flexible(child: _buildFollowerList(snapshot)),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFollowerList(
    AsyncSnapshot<List<Map<String, dynamic>>> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      return Center(
        child: Text(
          error is ApiException ? error.message : 'Pengikut gagal dimuat.',
          style: const TextStyle(color: PungutColors.muted),
        ),
      );
    }
    final followers = snapshot.data ?? const <Map<String, dynamic>>[];
    if (followers.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada pengikut.',
          style: TextStyle(color: PungutColors.muted),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      itemCount: followers.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final follower = followers[index];
        final username = follower['username'] as String? ?? 'pengguna';
        final name =
            follower['display_name'] as String? ??
            '${follower['first_name'] ?? ''} ${follower['last_name'] ?? ''}'
                .trim();
        final picture = follower['profile_picture_url'] as String?;
        final followerId = follower['id'] as int?;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: GestureDetector(
            onTap: followerId == null
                ? null
                : () => openUserProfile(context, followerId),
            child: CircleAvatar(
              child: picture == null || picture.isEmpty
                  ? Text(
                      username.isEmpty
                          ? 'U'
                          : username.characters.first.toUpperCase(),
                    )
                  : ClipOval(
                      child: Image.network(
                        picture,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Text(
                          username.isEmpty
                              ? 'U'
                              : username.characters.first.toUpperCase(),
                        ),
                      ),
                    ),
            ),
          ),
          title: Text(name.isEmpty ? username : name),
          subtitle: Text('@$username'),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionUser = context.watch<Session>().user;
    final userId = _profileUserId;
    if (userId == null) return _buildSignedOut(context);

    final isOwnProfile = sessionUser?.id == userId;
    if (!isOwnProfile && _profile == null) {
      if (_profileError != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_off_outlined,
                  size: 44,
                  color: PungutColors.muted,
                ),
                const SizedBox(height: 10),
                Text(_profileError!, textAlign: TextAlign.center),
                const SizedBox(height: 14),
                FilledButton.tonal(
                  onPressed: () => _refreshProfile(userId),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      }
      if (_profileLoading) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: PungutColors.green),
              SizedBox(height: 12),
              Text(
                'Memuat profil...',
                style: TextStyle(color: PungutColors.muted),
              ),
            ],
          ),
        );
      }
    }

    if (!isOwnProfile && _privateProfileRestricted && _profilePreview != null) {
      return _buildPrivateProfile(
        userId,
        _profilePreview!,
        isSignedIn: sessionUser != null,
      );
    }

    final profile = _profile ?? const <String, dynamic>{};
    final profileName = (profile['display_name'] as String?)?.trim();
    final sessionName = isOwnProfile
        ? (sessionUser?.displayName.trim() ?? '')
        : '';
    final displayName = profileName != null && profileName.isNotEmpty
        ? profileName
        : sessionName.isNotEmpty
        ? sessionName
        : '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}'.trim();
    final profileUsername = profile['username'] as String?;
    final username = profileUsername?.isNotEmpty == true
        ? profileUsername!
        : (isOwnProfile ? sessionUser?.username : null) ?? 'pengguna';
    final initial = displayName.trim().isEmpty
        ? 'P'
        : displayName.trim().characters.first.toUpperCase();
    final bio = profile['bio'] as String?;
    final neighborhood = (profile['neighborhood'] as String?)?.trim();
    final profilePictureUrl = profile['profile_picture_url'] as String?;
    final bannerUrl = profile['banner_url'] as String?;
    final followers = profile['follower_count'] as int?;
    final activities = _activities ?? const <ActivityItem>[];
    final totalWaste = activities.fold<double>(
      0,
      (total, activity) => total + activity.wasteCollected,
    );

    return RefreshIndicator(
      color: PungutColors.green,
      backgroundColor: Colors.white,
      onRefresh: () => _refreshProfile(userId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 218,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  height: 164,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildBannerImage(
                        bannerUrl: bannerUrl,
                        localBytes: _bannerBytes,
                      ),
                      if (isOwnProfile)
                        Positioned(
                          right: 12,
                          bottom: 10,
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              backgroundColor: const Color(0x9E19391F),
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Color(0x80FFFFFF),
                                width: 0.8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: _showBannerEditor,
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 15,
                            ),
                            label: const Text(
                              'Ubah banner',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (isOwnProfile)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Material(
                      color: const Color(0xEBFFFFFF),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Pengaturan',
                        style: IconButton.styleFrom(
                          minimumSize: const Size(36, 36),
                          fixedSize: const Size(36, 36),
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        iconSize: 20,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                SettingsPage(onNavigate: widget.onNavigate),
                          ),
                        ),
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ),
                  ),
                Positioned(
                  left: 18,
                  top: 130,
                  child: _ProfileAvatar(
                    initial: initial,
                    imageUrl: profilePictureUrl,
                    radius: 42,
                  ),
                ),
                if (isOwnProfile)
                  Positioned(
                    right: 18,
                    top: 171,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PungutColors.deepGreen,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: PungutColors.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EditProfilePage(
                              user: sessionUser!,
                              onNavigate: widget.onNavigate,
                            ),
                          ),
                        );
                        if (mounted) _loadProfile(userId);
                      },
                      child: const Text('Edit profil'),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName.isEmpty ? username : displayName,
                  style: const TextStyle(
                    color: PungutColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '@$username · ${neighborhood != null && neighborhood.isNotEmpty ? neighborhood : 'Komunitas PUNGUT'}',
                style: const TextStyle(color: PungutColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  bio == null || bio.trim().isEmpty
                      ? 'Tambahkan bio melalui halaman edit profil.'
                      : bio,
                  style: TextStyle(
                    color: bio == null || bio.trim().isEmpty
                        ? PungutColors.muted
                        : PungutColors.ink,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE9E9E6)),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ProfileStat(
                          value: _activities == null
                              ? '—'
                              : activities.length.toString(),
                          label: 'Aksi',
                        ),
                      ),
                      Container(width: 1, height: 30, color: PungutColors.line),
                      Expanded(
                        child: _ProfileStat(
                          value: _activities == null
                              ? '— kg'
                              : '${totalWaste.toStringAsFixed(1)} kg',
                          label: 'Terkumpul',
                        ),
                      ),
                      Container(width: 1, height: 30, color: PungutColors.line),
                      Expanded(
                        child: InkWell(
                          onTap: _showFollowerDetails,
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: _ProfileStat(
                              value: followers?.toString() ?? '—',
                              label: 'Pengikut',
                              showChevron: true,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isOwnProfile) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: (profile['is_following'] as bool? ?? false)
                        ? OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: PungutColors.ink,
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: PungutColors.line),
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _followActionLoading
                                ? null
                                : () => _followPrivateProfile(userId),
                            child: _followActionLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Batal Ikuti'),
                          )
                        : FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: PungutColors.green,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _followActionLoading
                                ? null
                                : () => _followPrivateProfile(userId),
                            child: _followActionLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Ikuti'),
                          ),
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PungutColors.deepGreen,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: PungutColors.line),
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const DashboardPage(),
                        ),
                      ),
                      icon: const _DashboardBentoIcon(
                        size: 18,
                        color: PungutColors.deepGreen,
                      ),
                      label: const Text(
                        'Dashboard Saya',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (context.select<Session, bool>((s) => s.isAdmin)) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: PungutColors.deepGreen,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: PungutColors.line),
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AdminDashboardPage(),
                          ),
                        ),
                        icon: const _AdminSlidersIcon(
                          size: 18,
                          color: PungutColors.deepGreen,
                        ),
                        label: const Text(
                          'Dashboard Admin',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_sections.length, (index) {
                      final selected = index == _selectedSection;
                      return Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: InkWell(
                          onTap: () => _selectSection(index, userId),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Column(
                              children: [
                                Text(
                                  _sections[index],
                                  style: TextStyle(
                                    color: selected
                                        ? PungutColors.ink
                                        : PungutColors.muted,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 2,
                                  width: selected ? 48 : 0,
                                  color: PungutColors.deepGreen,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const Divider(height: 1, color: PungutColors.line),
                const SizedBox(height: 14),
                _buildSelectedSection(profile),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivateProfile(
    int userId,
    Map<String, dynamic> preview, {
    required bool isSignedIn,
  }) {
    final username = (preview['username'] as String?)?.trim() ?? 'pengguna';
    final displayName = (preview['display_name'] as String?)?.trim() ?? '';
    final requestPending =
        preview['is_follow_request_pending'] as bool? ?? false;

    return RefreshIndicator(
      color: PungutColors.green,
      backgroundColor: Colors.white,
      onRefresh: () => _refreshProfile(userId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          Text(
            displayName.isEmpty ? username : displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: PungutColors.ink,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '@$username',
            textAlign: TextAlign.center,
            style: const TextStyle(color: PungutColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Center(
            child: FilledButton.icon(
              onPressed: requestPending || _followActionLoading
                  ? null
                  : () => _followPrivateProfile(userId),
              icon: _followActionLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      requestPending
                          ? Icons.hourglass_top
                          : Icons.person_add_alt_1_outlined,
                    ),
              label: Text(
                requestPending
                    ? 'Permintaan terkirim'
                    : isSignedIn
                    ? 'Ikuti'
                    : 'Masuk untuk mengikuti',
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Profil bersifat privat sehingga hanya follower yang bisa lihat.',
            textAlign: TextAlign.center,
            style: TextStyle(color: PungutColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSignedOut(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_outline,
              size: 64,
              color: PungutColors.muted,
            ),
            const SizedBox(height: 12),
            Text('Kamu belum masuk', style: text.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              'Masuk untuk melihat profil dan kontribusimu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const LoginPage())),
              child: const Text('Masuk'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const RegisterPage())),
              child: const Text('Daftar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedSection(Map<String, dynamic> profile) {
    switch (_selectedSection) {
      case 0:
        return _buildDataSection<ActivityItem>(
          title: 'Aktivitas terbaru',
          items: _activities,
          loading: _activitiesLoading,
          error: _activitiesError,
          onRetry: () {
            final userId = _profileUserId;
            if (userId != null) _loadActivities(userId);
          },
          emptyMessage: 'Belum ada aktivitas yang dapat ditampilkan.',
          itemBuilder: (activity) => _ActivityProfileCard(activity: activity),
        );
      case 1:
        return _buildDataSection<CleanupEvent>(
          title: 'Event terbaru',
          items: _userEvents,
          loading: _eventsLoading,
          error: _eventsError,
          onRetry: () {
            final userId = _profileUserId;
            if (userId != null) _loadEvents(userId);
          },
          emptyMessage: 'Belum ada event yang dapat ditampilkan.',
          itemBuilder: (event) => _EventProfileCard(event: event),
        );
      case 2:
        return _buildBadgeSection();
      default:
        final bio = profile['bio'] as String?;
        final neighborhood = profile['neighborhood'] as String?;
        final website = profile['website'] as String?;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tentang',
              style: TextStyle(
                color: PungutColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            _AboutProfileRow(
              icon: Icons.person_outline,
              text: bio?.trim().isNotEmpty == true
                  ? bio!
                  : 'Bio belum ditambahkan.',
            ),
            if (neighborhood?.trim().isNotEmpty == true)
              _AboutProfileRow(
                icon: Icons.location_on_outlined,
                text: neighborhood!,
              ),
            if (website?.trim().isNotEmpty == true)
              _AboutProfileRow(icon: Icons.link, text: website!),
          ],
        );
    }
  }

  Widget _buildDataSection<T>({
    required String title,
    required List<T>? items,
    required bool loading,
    required String? error,
    required VoidCallback onRetry,
    required String emptyMessage,
    required Widget Function(T) itemBuilder,
  }) {
    if (loading && items == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: title),
          const SizedBox(height: 20),
          const Center(child: CircularProgressIndicator()),
        ],
      );
    }
    if (error != null && items == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: title),
          const SizedBox(height: 8),
          Text(error, style: const TextStyle(color: PungutColors.muted)),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (items == null || items.isEmpty) {
      return _EmptySection(
        title: title,
        message: emptyMessage,
        icon: Icons.inbox_outlined,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: title),
        const SizedBox(height: 12),
        for (final item in items) ...[
          itemBuilder(item),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildBadgeSection() {
    final badges = _badges;
    if (_badgesLoading && badges == null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: 'Lencana'),
          SizedBox(height: 20),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }
    if (_badgesError != null && badges == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Lencana'),
          const SizedBox(height: 8),
          Text(
            _badgesError!,
            style: const TextStyle(color: PungutColors.muted),
          ),
          TextButton.icon(
            onPressed: () {
              final userId = _profileUserId;
              if (userId != null) _loadBadges(userId);
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (badges == null || badges.badges.isEmpty) {
      return const _EmptySection(
        title: 'Lencana',
        message: 'Belum ada informasi lencana.',
        icon: Icons.emoji_events_outlined,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(title: 'Lencana'),
        const SizedBox(height: 4),
        Text(
          '${badges.earnedCount} dari ${badges.totalCount} diraih · '
          'Streak ${badges.streak.current} minggu',
          style: const TextStyle(color: PungutColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        for (final badge in badges.badges) ...[
          _BadgeProfileCard(badge: badge),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      color: PungutColors.ink,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _ActivityProfileCard extends StatelessWidget {
  const _ActivityProfileCard({required this.activity});

  final ActivityItem activity;

  @override
  Widget build(BuildContext context) => _ProfileCard(
    icon: Icons.cleaning_services_outlined,
    title: activity.title,
    subtitle: activity.description.isEmpty
        ? activity.location
        : '${activity.location} · ${activity.description}',
    detail:
        '${activity.createdAt.toLocal().toString().split(' ').first} · '
        '${activity.durationMinutes} menit · '
        '${activity.wasteCollected.toStringAsFixed(1)} kg',
  );
}

class _EventProfileCard extends StatelessWidget {
  const _EventProfileCard({required this.event});

  final CleanupEvent event;

  @override
  Widget build(BuildContext context) => _ProfileCard(
    icon: Icons.event_outlined,
    title: event.title.isNotEmpty ? event.title : 'Event clean-up',
    subtitle: event.locationName.isNotEmpty
        ? event.locationName
        : event.description.isNotEmpty
        ? event.description
        : 'Lokasi belum tersedia',
    detail: [
      if (event.eventDate != null)
        event.eventDate!.toLocal().toString().split(' ').first,
      if (event.lifecycleStatusLabel.isNotEmpty) event.lifecycleStatusLabel,
      if (event.organizer.isNotEmpty) 'Oleh ${event.organizer}',
    ].join(' · '),
  );
}

class _BadgeProfileCard extends StatelessWidget {
  const _BadgeProfileCard({required this.badge});

  final BadgeInfo badge;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE9E9E6)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(
          badge.earned ? Icons.verified : Icons.emoji_events_outlined,
          color: badge.earned ? PungutColors.deepGreen : PungutColors.muted,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                badge.name,
                style: const TextStyle(
                  color: PungutColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                badge.description,
                style: const TextStyle(color: PungutColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: badge.progress),
              const SizedBox(height: 4),
              Text(
                badge.earned
                    ? 'Diraih'
                    : '${badge.current?.toStringAsFixed(0) ?? '0'}'
                          '${badge.unit == null ? '' : ' ${badge.unit}'}'
                          ' / ${badge.target}'
                          '${badge.unit == null ? '' : ' ${badge.unit}'}',
                style: const TextStyle(color: PungutColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String detail;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE9E9E6)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: PungutColors.deepGreen),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: PungutColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: PungutColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
              if (detail.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  detail,
                  style: const TextStyle(
                    color: PungutColors.deepGreen,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _AboutProfileRow extends StatelessWidget {
  const _AboutProfileRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: PungutColors.deepGreen),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.initial,
    required this.imageUrl,
    required this.radius,
  });

  final String initial;
  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: Colors.white,
        child: CircleAvatar(
          radius: radius - 4,
          backgroundColor: const Color(0xFF91CEBB),
          child: image == null || image.isEmpty
              ? _initial()
              : ClipOval(
                  child: Image.network(
                    image,
                    width: (radius - 4) * 2,
                    height: (radius - 4) * 2,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        width: (radius - 4) * 2,
                        height: (radius - 4) * 2,
                        color: PungutColors.softGreen,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: PungutColors.green,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (_, _, _) => _initial(),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _initial() => Text(
    initial,
    style: const TextStyle(
      color: PungutColors.ink,
      fontSize: 24,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _FollowerCountRow extends StatelessWidget {
  const _FollowerCountRow({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(color: PungutColors.ink)),
      Text(
        count.toString(),
        style: const TextStyle(
          color: PungutColors.deepGreen,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _DashboardBentoIcon extends StatelessWidget {
  const _DashboardBentoIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _DashboardBentoPainter(color)),
  );
}

class _DashboardBentoPainter extends CustomPainter {
  const _DashboardBentoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.12;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round;

    final inset = stroke / 2;
    final gap = s * 0.14;
    final colW = (s - stroke - gap) / 2;
    final tallH = (s - stroke - gap) * 0.58;
    final shortH = (s - stroke - gap) - tallH;
    final r = Radius.circular(s * 0.12);

    // Kiri atas (tinggi)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(inset, inset, colW, tallH), r),
      paint,
    );
    // Kanan atas (pendek)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inset + colW + gap, inset, colW, shortH),
        r,
      ),
      paint,
    );
    // Kiri bawah (pendek)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inset, inset + tallH + gap, colW, shortH),
        r,
      ),
      paint,
    );
    // Kanan bawah (tinggi)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inset + colW + gap, inset + shortH + gap, colW, tallH),
        r,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_DashboardBentoPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _AdminSlidersIcon extends StatelessWidget {
  const _AdminSlidersIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _AdminSlidersPainter(color)),
  );
}

class _AdminSlidersPainter extends CustomPainter {
  const _AdminSlidersPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Rect.fromLTWH(0, 0, s, s);
    canvas.saveLayer(rect, Paint());

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(s * 0.16)),
      Paint()..color = color,
    );

    final clearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final trackStroke = s * 0.10;
    final knobStroke = s * 0.14;
    final leftX = s * 0.34;
    final rightX = s * 0.66;
    final topY = s * 0.24;
    final bottomY = s * 0.76;

    // Dua garis vertikal slider
    clearPaint.strokeWidth = trackStroke;
    canvas.drawLine(Offset(leftX, topY), Offset(leftX, bottomY), clearPaint);
    canvas.drawLine(Offset(rightX, topY), Offset(rightX, bottomY), clearPaint);

    // Knob horizontal (kiri di bawah, kanan di atas)
    clearPaint.strokeWidth = knobStroke;
    canvas.drawLine(
      Offset(leftX - s * 0.11, s * 0.63),
      Offset(leftX + s * 0.11, s * 0.63),
      clearPaint,
    );
    canvas.drawLine(
      Offset(rightX - s * 0.11, s * 0.37),
      Offset(rightX + s * 0.11, s * 0.37),
      clearPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_AdminSlidersPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.value,
    required this.label,
    this.showChevron = false,
  });

  final String value;
  final String label;
  final bool showChevron;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(
          color: PungutColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 2),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(color: PungutColors.muted, fontSize: 11),
          ),
          if (showChevron) ...[
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right,
              size: 13,
              color: PungutColors.muted,
            ),
          ],
        ],
      ),
    ],
  );
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: PungutColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE9E9E6)),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: PungutColors.muted),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: PungutColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    ],
  );
}
