# assets/icons/

Folder untuk icon SVG kustom.

## Cara menggunakan SVG icon:
```dart
import 'package:flutter_svg/flutter_svg.dart';

SvgPicture.asset(
  'assets/icons/qris.svg',
  colorFilter: ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
  width: 24,
  height: 24,
)
```

## Icon yang direkomendasikan untuk ditambahkan:
- `qris.svg` — Icon QRIS
- `printer.svg` — Icon printer thermal
- `thai_tea.svg` — Icon minuman
