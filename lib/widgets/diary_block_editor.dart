import 'package:flutter/foundation.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_block.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

/// Reorderable list of text and photo blocks.
class DiaryBlockEditor extends StatelessWidget {
  const DiaryBlockEditor({
    super.key,
    required this.blocks,
    required this.onBlocksChanged,
    this.bodyFocusNode,
  });

  final FocusNode? bodyFocusNode;
  final List<DiaryBlock> blocks;
  final ValueChanged<List<DiaryBlock>> onBlocksChanged;

  void _renumber(List<DiaryBlock> list) {
    for (var i = 0; i < list.length; i++) {
      list[i] = list[i].copyWith(position: i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(blocks.length, (i) {
          final block = blocks[i];
          if (block.type == BlockType.photo) {
            return Padding(
              key: ValueKey('block_$i'),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.photoRadius),
                    child: SizedBox(
                      width: double.infinity,
                      height: 180,
                      child: _PhotoThumb(path: block.content, expand: true),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          final next = List<DiaryBlock>.from(blocks)
                            ..removeAt(i);
                          _renumber(next);
                          onBlocksChanged(next);
                        },
                        child: const SizedBox(
                          width: 28,
                          height: 28,
                          child: Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Text(
                      block.content,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return Padding(
            key: ValueKey('block_$i'),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: _BlockTextField(
              focusNode: i == blocks.indexWhere((b) => b.type == BlockType.text)
                  ? bodyFocusNode
                  : null,
              text: block.content,
              onChanged: (v) {
                final next = List<DiaryBlock>.from(blocks);
                next[i] = block.copyWith(content: v);
                onBlocksChanged(next);
              },
            ),
          );
        }),
      ],
    );
  }
}

class _BlockTextField extends StatefulWidget {
  const _BlockTextField({
    required this.text,
    required this.onChanged,
    this.focusNode,
  });
  final FocusNode? focusNode;
  final String text;
  final ValueChanged<String> onChanged;

  @override
  State<_BlockTextField> createState() => _BlockTextFieldState();
}

class _BlockTextFieldState extends State<_BlockTextField> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.text);
  }

  @override
  void didUpdateWidget(_BlockTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text && _ctrl.text != widget.text) {
      _ctrl.text = widget.text;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      focusNode: widget.focusNode,
      textAlign: TextAlign.start,
      decoration: InputDecoration(
        hintText: AppLocalizations.of(context).bodyHint,
        border: InputBorder.none,
      ),
      maxLines: null,
      onChanged: widget.onChanged,
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.path, this.expand = false});
  final String path;
  final bool expand;

  Future<File?> _resolve() async {
    final direct = File(path);
    if (await direct.exists()) return direct;
    try {
      final resolved = await StorageService().getImageFile(path);
      if (await resolved.exists()) return resolved;
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return FutureBuilder<Uint8List?>(
        future: StorageService().readImageBytes(path),
        builder: (context, snap) => snap.data == null
            ? const Icon(Icons.image_outlined)
            : Image.memory(
                snap.data!,
                width: expand ? double.infinity : 48,
                height: expand ? double.infinity : 48,
                fit: BoxFit.cover,
              ),
      );
    }
    return FutureBuilder<File?>(
      future: _resolve(),
      builder: (context, snap) {
        final file = snap.data;
        if (file != null) {
          return Image.file(
            file,
            width: expand ? double.infinity : 48,
            height: expand ? double.infinity : 48,
            fit: BoxFit.cover,
          );
        }
        return SizedBox(
          width: expand ? double.infinity : 48,
          height: expand ? double.infinity : 48,
          child: const Icon(Icons.image_outlined),
        );
      },
    );
  }
}
