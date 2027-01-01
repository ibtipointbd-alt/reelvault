"""Applies ReelVault app label and launcher icons to the generated Android project."""

from pathlib import Path
import re
import shutil

manifest_path = Path("android/app/src/main/AndroidManifest.xml")
if manifest_path.exists():
    text = manifest_path.read_text(encoding="utf-8")
    updated = re.sub(
        r'android:label="[^"]*"',
        'android:label="ReelVault"',
        text,
        count=1,
    )
    if updated != text:
        manifest_path.write_text(updated, encoding="utf-8")
        print("Updated AndroidManifest.xml label to ReelVault.")
    else:
        print("AndroidManifest.xml label unchanged.")

icon_map = {
    "ic_launcher_mdpi.png": "mipmap-mdpi",
    "ic_launcher_hdpi.png": "mipmap-hdpi",
    "ic_launcher_xhdpi.png": "mipmap-xhdpi",
    "ic_launcher_xxhdpi.png": "mipmap-xxhdpi",
    "ic_launcher_xxxhdpi.png": "mipmap-xxxhdpi",
}

res_root = Path("android/app/src/main/res")
icon_src_root = Path("assets/icon")
for src_name, target_dir in icon_map.items():
    src = icon_src_root / src_name
    dst_dir = res_root / target_dir
    if src.exists() and dst_dir.exists():
        shutil.copy2(src, dst_dir / "ic_launcher.png")
        print(f"Copied {src_name} -> {dst_dir / 'ic_launcher.png'}")
