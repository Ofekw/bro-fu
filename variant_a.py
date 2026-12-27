"""Not for main: ONE HIT on the score instead of the big word at the bottom edge."""
CHANGES = [
    ("game/ui/herald.gd", "&\"sudden\" when _series.rules.disarms:", "&\"sudden\" when false:"),
    ("game/ui/board.gd", "\t\t\tsay(\"SUDDEN DEATH\", 1.2)", "\t\t\tsay(\"SUDDEN DEATH\", 1.2)\n\t\telse:\n\t\t\tsay(\"ONE HIT \" + Icon.SKULL, 2.0)"),
]
for path, old, new in CHANGES:
    with open(path, encoding="utf-8", newline="") as file:
        text = file.read()
    if "\r\n" in text:
        new = new.replace("\n", "\r\n")
    assert text.count(old) == 1, f"\"{old}\" is {text.count(old)} times in {path}"
    with open(path, "w", encoding="utf-8", newline="") as file:
        file.write(text.replace(old, new))
print("variant A")