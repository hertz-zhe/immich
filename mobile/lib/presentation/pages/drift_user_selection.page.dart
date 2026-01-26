import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:immich_mobile/domain/models/album/album.model.dart';
import 'package:immich_mobile/domain/models/user.model.dart';
import 'package:immich_mobile/extensions/asyncvalue_extensions.dart';
import 'package:immich_mobile/extensions/build_context_extensions.dart';
import 'package:immich_mobile/providers/infrastructure/db.provider.dart';
import 'package:immich_mobile/providers/infrastructure/remote_album.provider.dart';
import 'package:immich_mobile/providers/user.provider.dart';
import 'package:immich_mobile/widgets/common/user_circle_avatar.dart';
import 'package:immich_mobile/presentation/widgets/album/album_user_bottom_sheet.dart';

// TODO: Refactor this provider when we have user provider/service/repository pattern in place
final driftUsersProvider = FutureProvider.autoDispose<List<UserDto>>((ref) async {
  final drift = ref.watch(driftProvider);
  final currentUser = ref.watch(currentUserProvider);

  final userEntities = await drift.managers.userEntity.get();

  final users = userEntities
      .map(
        (entity) => UserDto(
          id: entity.id,
          name: entity.name,
          email: entity.email,
          isPartnerSharedBy: false,
          isPartnerSharedWith: false,
          avatarColor: entity.avatarColor,
          memoryEnabled: true,
          inTimeline: true,
          profileChangedAt: entity.profileChangedAt,
          hasProfileImage: entity.hasProfileImage,
        ),
      )
      .toList();

  users.removeWhere((u) => currentUser?.id == u.id);

  return users;
});

@RoutePage()
class DriftUserSelectionPage extends HookConsumerWidget {
  final RemoteAlbum album;

  const DriftUserSelectionPage({super.key, required this.album});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<UserDto>> suggestedShareUsers = ref.watch(driftUsersProvider);
    final sharedUsersList = useState<Map<String, ({UserDto user, AlbumUserRole role})>>({});

    addNewUsersHandler() {
      context.maybePop(sharedUsersList.value.values.map((e) => (userId: e.user.id, role: e.role)).toList());
    }

    void onRoleSelected(UserDto user, AlbumUserRole role) {
      final newMap = Map<String, ({UserDto user, AlbumUserRole role})>.from(sharedUsersList.value);
      newMap[user.id] = (user: user, role: role);
      sharedUsersList.value = newMap;
    }

    void onRemoveUser(UserDto user) {
      final newMap = Map<String, ({UserDto user, AlbumUserRole role})>.from(sharedUsersList.value);
      newMap.remove(user.id);
      sharedUsersList.value = newMap;
    }

    void onAddUser(UserDto user) {
      final newMap = Map<String, ({UserDto user, AlbumUserRole role})>.from(sharedUsersList.value);
      newMap[user.id] = (user: user, role: AlbumUserRole.viewer);
      sharedUsersList.value = newMap;
    }

    void showRoleSelectionBottomSheet(UserDto user) {
      final currentRole = sharedUsersList.value[user.id]?.role ?? AlbumUserRole.viewer;

      showModalBottomSheet(
        context: context,
        builder: (context) {
          return AlbumUserBottomSheet(
            user: user,
            currentRole: currentRole,
            onRoleSelected: (role) => onRoleSelected(user, role),
            onRemove: onRemoveUser,
            isOwner: true,
          );
        },
      );
    }

    Widget buildSelectedUserList() {
      if (sharedUsersList.value.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'selected'.tr(),
              style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          ...sharedUsersList.value.values.map((entry) {
            return ListTile(
              leading: UserCircleAvatar(user: entry.user),
              title: Text(entry.user.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              subtitle: Text(entry.user.email, style: const TextStyle(fontSize: 12)),
              trailing: TextButton.icon(
                onPressed: () => showRoleSelectionBottomSheet(entry.user),
                icon: Icon(
                  entry.role == AlbumUserRole.editor ? Icons.edit_rounded : Icons.visibility_rounded,
                  size: 16,
                ),
                label: Text(
                  entry.role == AlbumUserRole.editor ? 'role_editor'.tr() : 'role_viewer'.tr(),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            );
          }),
          const Divider(),
        ],
      );
    }

    Widget buildSuggestionsList(List<UserDto> users) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'suggestions'.tr(),
              style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          if (users.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text('album_share_no_users'.tr(), style: const TextStyle(fontSize: 14)),
            ),
          ListView.builder(
            primary: false,
            shrinkWrap: true,
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final isSelected = sharedUsersList.value.containsKey(user.id);
              return ListTile(
                leading: isSelected
                    ? CircleAvatar(
                        backgroundColor: context.primaryColor,
                        child: const Icon(Icons.check_rounded, size: 25),
                      )
                    : UserCircleAvatar(user: user),
                title: Text(user.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                subtitle: Text(user.email, style: const TextStyle(fontSize: 12)),
                onTap: () {
                  if (isSelected) {
                    onRemoveUser(user);
                  } else {
                    onAddUser(user);
                  }
                },
              );
            },
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('invite_to_album').tr(),
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            context.maybePop(null);
          },
        ),
        actions: [
          TextButton(
            onPressed: sharedUsersList.value.isEmpty ? null : addNewUsersHandler,
            child: const Text("add", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)).tr(),
          ),
        ],
      ),
      body: suggestedShareUsers.widgetWhen(
        onData: (users) {
          // Get shared users for this album from the database
          final sharedUsers = ref.watch(remoteAlbumSharedUsersProvider(album.id));

          return sharedUsers.when(
            data: (albumSharedUsers) {
              // Filter out users that are already shared with this album and the owner
              final filteredUsers = users.where((user) {
                return !albumSharedUsers.any((sharedUser) => sharedUser.$1.id == user.id) && user.id != album.ownerId;
              }).toList();

              return ListView(children: [buildSelectedUserList(), buildSuggestionsList(filteredUsers)]);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) {
              // If we can't load shared users, just filter out the owner
              final filteredUsers = users.where((user) => user.id != album.ownerId).toList();
              return ListView(children: [buildSelectedUserList(), buildSuggestionsList(filteredUsers)]);
            },
          );
        },
      ),
    );
  }
}
