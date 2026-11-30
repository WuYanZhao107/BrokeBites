import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../l10n/lang.dart';

/// 网络图片缩略图：圆角、加载中占位、加载失败显示图标，点击放大。
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({
    super.key,
    required this.url,
    required this.size,
    required this.onTap,
  });

  final String url;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: tr('查看大图', 'View photo'),
      child: GestureDetector(
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.md),
            child: SizedBox.square(
              dimension: size,
              child: Image.network(
                url,
                fit: BoxFit.cover,
                // 缩略图按实际显示尺寸解码，省内存
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : ColoredBox(color: scheme.surfaceContainerHigh),
                errorBuilder: (context, error, stack) => ColoredBox(
                  color: scheme.surfaceContainerHigh,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 全屏看图：左右滑动切换，双指 / 滚轮缩放。
Future<void> showPhotoViewer(
  BuildContext context, {
  required List<String> urls,
  int initialIndex = 0,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.9),
    builder: (context) => _PhotoViewer(urls: urls, initialIndex: initialIndex),
  );
}

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.urls, required this.initialIndex});

  final List<String> urls;
  final int initialIndex;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.urls.length,
          onPageChanged: (index) => setState(() => _index = index),
          itemBuilder: (context, index) => InteractiveViewer(
            maxScale: 4,
            child: Center(
              child: Image.network(widget.urls[index], fit: BoxFit.contain),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + Space.md,
          right: Space.md,
          child: IconButton.filledTonal(
            tooltip: tr('关闭', 'Close'),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ),
        if (widget.urls.length > 1)
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + Space.xl,
            left: 0,
            right: 0,
            child: Text(
              '${_index + 1} / ${widget.urls.length}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
      ],
    );
  }
}
