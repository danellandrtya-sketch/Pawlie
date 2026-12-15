import 'package:flutter/material.dart';

List<String> extractPetPhotos(dynamic rawFotos, dynamic rawSingleFoto) {
  final List<String> result = [];
  void addIfValid(String val) {
    final clean = val.trim();
    if ((clean.startsWith('http://') || clean.startsWith('https://')) && !result.contains(clean)) {
      result.add(clean);
    }
  }
  if (rawFotos is List) {
    for (final item in rawFotos) {
      if (item != null) addIfValid(item.toString());
    }
  }
  if (rawSingleFoto != null) {
    for (final part in rawSingleFoto.toString().split(RegExp(r'[|,]'))) {
      addIfValid(part);
    }
  }
  return result;
}

class PetPortraitGallery extends StatefulWidget {
  final List<String> photos;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final double height;

  const PetPortraitGallery({
    super.key,
    required this.photos,
    required this.fallbackIcon,
    required this.fallbackColor,
    this.height = 380,
  });

  @override
  State<PetPortraitGallery> createState() => _PetPortraitGalleryState();
}

class _PetPortraitGalleryState extends State<PetPortraitGallery> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (widget.photos.isEmpty) return;
    final clamped = index.clamp(0, widget.photos.length - 1);
    _controller.animateToPage(clamped, duration: const Duration(milliseconds: 260), curve: Curves.easeInOut);
    setState(() => _currentIndex = clamped);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) {
      return Container(
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(color: const Color(0xFFEAF0F8), borderRadius: BorderRadius.circular(22)),
        child: Center(child: Icon(widget.fallbackIcon, size: 76, color: widget.fallbackColor)),
      );
    }

    return SizedBox(height: widget.height, width: double.infinity,
      child: ClipRRect(borderRadius: BorderRadius.circular(22),
        child: Stack(fit: StackFit.expand, children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.photos.length,
            onPageChanged: (idx) => setState(() => _currentIndex = idx),
            itemBuilder: (_, idx) => Image.network(
              widget.photos[idx],
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFFEAF0F8),
                child: Center(child: Icon(widget.fallbackIcon, size: 72, color: widget.fallbackColor)),
              ),
            ),
          ),
          if (widget.photos.length > 1) ...[
            Positioned(left: 10, top: 0, bottom: 0, child: Center(
              child: _NavArrowButton(icon: Icons.chevron_left_rounded, enabled: _currentIndex > 0, onTap: () => _goTo(_currentIndex - 1)),
            )),
            Positioned(right: 10, top: 0, bottom: 0, child: Center(
              child: _NavArrowButton(icon: Icons.chevron_right_rounded, enabled: _currentIndex < widget.photos.length - 1, onTap: () => _goTo(_currentIndex + 1)),
            )),
            Positioned(bottom: 12, left: 0, right: 0, child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.photos.length, (idx) {
                final active = idx == _currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(color: active ? Colors.white : Colors.white.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(99)),
                );
              }),
            )),
          ],
        ]),
      ),
    );
  }
}

class _NavArrowButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _NavArrowButton({required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: enabled ? 0.42 : 0.18),
      shape: const CircleBorder(),
      child: InkWell(customBorder: const CircleBorder(), onTap: enabled ? onTap : null,
        child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 24, color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.5))),
      ),
    );
  }
}

class PetCatalogPhotoBox extends StatelessWidget {
  final List<String> photos;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final double width;
  final double height;
  final double radius;

  const PetCatalogPhotoBox({
    super.key,
    required this.photos,
    required this.fallbackIcon,
    required this.fallbackColor,
    this.width = 84,
    this.height = 112,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final firstUrl = photos.isNotEmpty ? photos.first : '';
    return ClipRRect(borderRadius: BorderRadius.circular(radius),
      child: Container(width: width, height: height, color: const Color(0xFFEAF0F8),
        child: firstUrl.isNotEmpty
            ? Image.network(firstUrl, fit: BoxFit.cover, alignment: Alignment.topCenter,
                errorBuilder: (_, __, ___) => Center(child: Icon(fallbackIcon, size: 34, color: fallbackColor)))
            : Center(child: Icon(fallbackIcon, size: 34, color: fallbackColor)),
      ),
    );
  }
}
