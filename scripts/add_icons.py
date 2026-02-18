import pathlib

# Add default icon to any adhkar category missing it
path = pathlib.Path(r"c:\Users\ABDOUPC\Desktop\quran_app\mushafuk_quran\assets\Adhkar-json-main\adhkar.json")
lines = path.read_text(encoding="utf-8").splitlines(True)
out: list[str] = []
added = 0
for idx, line in enumerate(lines):
    out.append(line)
    if "\"category\":" in line:
        j = idx + 1
        while j < len(lines) and lines[j].strip() == "":
            j += 1
        if j >= len(lines) or "\"icon\"" not in lines[j]:
            prefix = line[: len(line) - len(line.lstrip())]
            out.append(f"{prefix}\"icon\": \"assets/images/adkar.png\",\n")
            added += 1
path.write_text("".join(out), encoding="utf-8")
print(f"added {added} icon fields")
