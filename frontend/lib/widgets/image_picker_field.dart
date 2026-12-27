import 'dart:typed_data';

import 'package:flutter/material.dart';

class ImagePickerField extends StatelessWidget {
  const ImagePickerField({
    super.key,
    required this.label,
    required this.imageBytes,
    required this.onPick,
    required this.onClear,
    this.isBusy = false,
    this.previewMaxWidth = double.infinity,
  });

  final String label;
  final Uint8List? imageBytes;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final bool isBusy;
  final double previewMaxWidth;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageBytes != null;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: previewMaxWidth),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  color: Colors.grey[200],
                  child: hasImage
                      ? Image.memory(imageBytes!, fit: BoxFit.cover)
                      : Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 44,
                            color: Colors.grey[600],
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: isBusy ? null : onPick,
                icon: const Icon(Icons.photo_library),
                label: Text(hasImage ? 'Change image' : 'Select image'),
              ),
              if (hasImage)
                TextButton.icon(
                  onPressed: isBusy ? null : onClear,
                  icon: const Icon(Icons.close),
                  label: const Text('Remove'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
