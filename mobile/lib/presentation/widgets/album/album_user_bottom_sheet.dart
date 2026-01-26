import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:immich_mobile/domain/models/album/album.model.dart';
import 'package:immich_mobile/domain/models/user.model.dart';

class AlbumUserBottomSheet extends StatelessWidget {
  final UserDto user;
  final AlbumUserRole currentRole;
  final Function(AlbumUserRole) onRoleSelected;
  final Function(UserDto) onRemove;
  final bool isOwner;
  final bool isCurrentUser;

  const AlbumUserBottomSheet({
    super.key,
    required this.user,
    required this.currentRole,
    required this.onRoleSelected,
    required this.onRemove,
    required this.isOwner,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isCurrentUser) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.exit_to_app_rounded),
              title: const Text("leave_album").tr(),
              onTap: () {
                onRemove(user);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      );
    }

    if (!isOwner) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      child: RadioGroup<AlbumUserRole>(
        groupValue: currentRole,
        onChanged: (value) {
          if (value != null) {
            onRoleSelected(value);
            Navigator.pop(context);
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<AlbumUserRole>(title: Text('role_editor'.tr()), value: AlbumUserRole.editor),
            RadioListTile<AlbumUserRole>(title: Text('role_viewer'.tr()), value: AlbumUserRole.viewer),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text('remove_user'.tr(), style: const TextStyle(color: Colors.red)),
              onTap: () {
                onRemove(user);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
