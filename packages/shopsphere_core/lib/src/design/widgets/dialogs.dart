import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../tokens.dart';
import 'common.dart';

/// Header used at the top of every ShopSphere bottom sheet: optional icon, title and supporting text.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.message, this.icon, this.tone = Tone.info});
  final String title;
  final String? message;
  final IconData? icon;
  final Tone tone;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (icon != null) ...[IconBox(icon!, tone: tone, size: 48), const SizedBox(height: 14)],
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        if (message != null) ...[const SizedBox(height: 6), Text(message!, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary))],
      ]);
}

/// Opens a ShopSphere-styled bottom sheet with consistent padding and keyboard handling.
Future<T?> showAppSheet<T>(BuildContext context, {required Widget Function(BuildContext context) builder, bool scrollable = true}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: scrollable ? SingleChildScrollView(child: builder(ctx)) : builder(ctx),
      ),
    );

/// Centered dialog with an icon, title, message and up to two actions.
Future<bool> showAppDialog(
  BuildContext context, {
  required String title,
  String? message,
  IconData icon = Icons.info_outline_rounded,
  Tone tone = Tone.info,
  String confirmLabel = 'OK',
  String? cancelLabel,
  bool destructive = false,
  Widget? content,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IconBox(icon, tone: destructive ? Tone.error : tone, size: 52),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.titleLarge),
            if (message != null) ...[const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary))],
            if (content != null) ...[const SizedBox(height: 16), content],
            const SizedBox(height: 20),
            Row(children: [
              if (cancelLabel != null) ...[
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel))),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.error) : null,
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(confirmLabel),
                ),
              ),
            ]),
          ]),
        ),
      ),
    ),
  );
  return r ?? false;
}

/// Confirmation bottom sheet with an optional text field (reason, note, amount). Returns the text, or null if dismissed.
Future<String?> showConfirmSheet(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String? fieldLabel,
  bool fieldRequired = false,
  bool destructive = false,
  IconData? icon,
  TextInputType? keyboardType,
  String? initialValue,
}) {
  final controller = TextEditingController(text: initialValue);
  final formKey = GlobalKey<FormState>();
  return showAppSheet<String>(
    context,
    builder: (ctx) => Form(
      key: formKey,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(title: title, message: message, icon: icon ?? (destructive ? Icons.warning_amber_rounded : Icons.help_outline_rounded), tone: destructive ? Tone.error : Tone.info),
        if (fieldLabel != null) ...[
          const SizedBox(height: 18),
          TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: keyboardType,
            maxLines: keyboardType == TextInputType.number ? 1 : 3,
            minLines: 1,
            decoration: InputDecoration(labelText: fieldLabel),
            validator: fieldRequired ? (v) => (v == null || v.trim().isEmpty) ? 'This is required' : null : null,
          ),
        ],
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.error) : null,
              onPressed: () {
                if (formKey.currentState?.validate() ?? true) Navigator.pop(ctx, controller.text.trim());
              },
              child: Text(confirmLabel),
            ),
          ),
        ]),
      ]),
    ),
  );
}

/// A list of choices in a styled sheet (replaces default popup menus for important actions).
Future<T?> showChoiceSheet<T>(BuildContext context, {required String title, required List<(T, String, IconData)> options, T? selected}) => showAppSheet<T>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height: 10),
        for (final o in options)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: IconBox(o.$3, size: 36),
            title: Text(o.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: o.$1 == selected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
            onTap: () => Navigator.pop(ctx, o.$1),
          ),
      ]),
    );

/// A picked (and cropped) image ready to upload.
class PickedImage {
  const PickedImage(this.bytes, this.name);
  final Uint8List bytes;
  final String name;
}

enum CropShape { square, banner, free, circle }

/// Lets the user choose camera or gallery, then crop. Returns null if cancelled.
Future<PickedImage?> pickAndCropImage(BuildContext context, {CropShape shape = CropShape.square, String title = 'Add a photo', bool allowCamera = true, int maxWidth = 1600}) async {
  ImageSource? source = ImageSource.gallery;
  if (allowCamera) {
    source = await showChoiceSheet<ImageSource>(context, title: title, options: const [
      (ImageSource.camera, 'Take a photo', Icons.photo_camera_outlined),
      (ImageSource.gallery, 'Choose from gallery', Icons.photo_library_outlined),
    ]);
  }
  if (source == null) return null;
  final file = await ImagePicker().pickImage(source: source, maxWidth: maxWidth.toDouble(), imageQuality: 90);
  if (file == null) return null;
  return cropFile(file.path, file.name, shape: shape);
}

/// Picks several gallery images and crops each one (product photos).
Future<List<PickedImage>> pickAndCropMany({int limit = 8, CropShape shape = CropShape.square}) async {
  final files = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 90, limit: limit < 2 ? 2 : limit);
  final out = <PickedImage>[];
  for (final f in files.take(limit)) {
    final c = await cropFile(f.path, f.name, shape: shape);
    if (c != null) out.add(c);
  }
  return out;
}

Future<PickedImage?> cropFile(String path, String name, {CropShape shape = CropShape.square}) async {
  final ratio = switch (shape) {
    CropShape.square || CropShape.circle => const CropAspectRatio(ratioX: 1, ratioY: 1),
    CropShape.banner => const CropAspectRatio(ratioX: 3, ratioY: 1),
    CropShape.free => null,
  };
  final cropped = await ImageCropper().cropImage(
    sourcePath: path,
    aspectRatio: ratio,
    compressQuality: 85,
    compressFormat: ImageCompressFormat.jpg,
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: 'Crop photo',
        toolbarColor: AppColors.navy,
        toolbarWidgetColor: Colors.white,
        statusBarLight: false,
        activeControlsWidgetColor: AppColors.primary,
        backgroundColor: Colors.black,
        cropStyle: shape == CropShape.circle ? CropStyle.circle : CropStyle.rectangle,
        lockAspectRatio: shape != CropShape.free,
        hideBottomControls: false,
      ),
      IOSUiSettings(title: 'Crop photo', aspectRatioLockEnabled: shape != CropShape.free, cropStyle: shape == CropShape.circle ? CropStyle.circle : CropStyle.rectangle),
    ],
  );
  if (cropped == null) return null;
  final base = name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name;
  return PickedImage(await cropped.readAsBytes(), '$base.jpg');
}
