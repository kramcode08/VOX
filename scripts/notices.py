"""Collect notices from the packages resolved for this build."""
import json, subprocess
from pathlib import Path

metadata = json.loads(subprocess.check_output([
    "cargo", "metadata", "--locked", "--offline", "--format-version", "1",
    "--filter-platform", "aarch64-apple-darwin", "--manifest-path","src-tauri/Cargo.toml"
]))
packages = []
for p in metadata["packages"]:
    if p["source"]:
        packages.append((p["name"]+" "+p["version"], Path(p["manifest_path"]).parent, p["license"] or "see source"))
for name in ["react","react-dom","scheduler","lucide-react","@tauri-apps/api"]:
    base = Path("node_modules",name)
    manifest = json.loads((base/"package.json").read_text())
    packages.append((name+" "+manifest["version"],base,manifest["license"]))
packages.append(("whisper.cpp 1.9.5 and ggml",Path(".build/whisper.cpp-1.9.5"),"MIT"))
with open(".build/Open-source-notices.txt","w") as out:
    print("VOX • Open source components, including build dependencies",file=out)
    for name,base,license_id in sorted(packages):
        print("\n\n"+name+"  ("+license_id+")\n",file=out)
        for file in sorted(base.iterdir()):
            if file.is_file() and file.name.lower().startswith(("license","licence","notice","copying","copyright")):
                print(file.read_text(errors="replace"),file=out)
