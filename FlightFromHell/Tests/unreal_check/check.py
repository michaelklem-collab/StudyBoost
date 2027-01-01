#!/usr/bin/env python3
"""Type-checks the Unreal layer against FakeUnreal.h, and lints what Unreal's header tool would complain about.

    python3 check.py [build folder]        needs clang++

Passing this does not mean the project compiles in Unreal. See FakeUnreal.h.
"""
import concurrent.futures, os, pathlib, re, subprocess, sys, tempfile

here = pathlib.Path(__file__).resolve().parent
source = here.parent.parent / "Source" / "FlightFromHell"
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp(prefix="lpcheck")).resolve()
shims, gen = out / "shims", out / "gen"
for d in (shims, gen):
    d.mkdir(parents=True, exist_ok=True)
problems = []
def complain(path, text): problems.append(f"{path.relative_to(source)}: {text}")

headers = sorted(p for p in source.rglob("*.h"))
cpps = sorted(p for p in source.rglob("*.cpp"))
text = {p: p.read_text() for p in headers + cpps}
def bare(s): return re.sub(r"//[^\n]*|/\*.*?\*/", lambda m: "\n" * m.group().count("\n"), s, flags=re.S)

def split_args(s):
    parts, depth, cur = [], 0, ""
    for c in s:
        depth += c in "<(["; depth -= c in ">)]"
        if c == "," and depth == 0: parts.append(cur); cur = ""
        else: cur += c
    return parts + [cur] if cur.strip() else parts

# A tiny stand-in for Unreal's header tool.
rpc_bodies = ['#include "FakeUnreal.h"']
classes = {}
for path in headers:
    code = bare(text[path])
    if "GENERATED_BODY" not in code: continue
    includes = re.findall(r'#include\s+["<]([^">]+)', code)
    if includes[-1] != path.stem + ".generated.h": complain(path, "the generated header must be the last include")
    lines = [f"#undef CURRENT_FILE_ID", f"#define CURRENT_FILE_ID FID_{path.stem}"]
    for m in re.finditer(r"\bGENERATED_BODY\(\)", code):
        line = code.count("\n", 0, m.start()) + 1
        head = [h for h in re.finditer(r"\b(class|struct)\s+(\w+)(?:\s*:\s*public\s+([\w:]+)[^{;]*)?\s*\{", code[:m.start()])][-1]
        kind, name, base = head.group(1), head.group(2), head.group(3)
        depth, end = 1, m.end()
        while depth: depth += (code[end] == "{") - (code[end] == "}"); end += 1
        inside = code[m.end():end - 1]
        if kind == "struct":
            lines.append(f"#define FID_{path.stem}_{line}_BODY static UScriptStruct* StaticStruct();"); continue
        body = [f"using ThisClass = {name};"] + ([f"using Super = {base}; static UClass* StaticClass();"] if base else [])
        for spec, ret, fn, args in re.findall(r"UFUNCTION\(([^)]*)\)\s*(?:virtual\s+)?(\w+)\s+(\w+)\(([^)]*)\)", inside):
            if re.search(r"\b(Server|Client|NetMulticast)\b", spec):
                if not re.search(r"\b(Reliable|Unreliable)\b", spec): complain(path, f"{name}::{fn} must say Reliable or Unreliable")
                body.append(f"void {fn}_Implementation({args});")
                names = ", ".join(re.search(r"(\w+)\s*$", a).group(1) for a in split_args(args))
                rpc_bodies.append(f'#include "{path.relative_to(source)}"\nvoid {name}::{fn}({args}) {{ {fn}_Implementation({names}); }}')
        lines.append(f"#define FID_{path.stem}_{line}_BODY public: {' '.join(body)} private:")
        classes[name] = (path, base, inside)
        if base: rpc_bodies.append(f'#include "{path.relative_to(source)}"\nUClass* {name}::StaticClass() {{ return nullptr; }}')
    (gen / f"{path.stem}.generated.h").write_text("\n".join(lines) + "\n")
(gen / "Generated.cpp").write_text("\n".join(rpc_bodies) + "\n")

all_code = "\n".join(bare(t) for t in text.values())
for name, (path, base, inside) in classes.items():
    replicated = re.findall(r"UPROPERTY\(([^)]*\bReplicated(?:Using\s*=\s*\w+)?[^)]*)\)\s*[\w<>:, ]+?\s+(\w+)\s*(?:=|;)", inside)
    listed = set(re.findall(rf"DOREPLIFETIME(?:_CONDITION)?\({name},\s*(\w+)", all_code))
    for spec, prop in replicated:
        if prop not in listed: complain(path, f"{name}::{prop} is Replicated but never registered")
        using = re.search(r"ReplicatedUsing\s*=\s*(\w+)", spec)
        if using and not re.search(rf"UFUNCTION\(\)\s*void {using.group(1)}\(\)", inside): complain(path, f"{name}::{using.group(1)} must be a UFUNCTION")
    for prop in listed - {p for _, p in replicated}: complain(path, f"{name}::{prop} is registered but not Replicated")
    for fn in re.findall(rf"AddDynamic\(this, &{name}::(\w+)\)", all_code):
        if not re.search(rf"UFUNCTION\(\)\s*void {fn}\(", inside): complain(path, f"{name}::{fn} is bound with AddDynamic so must be a UFUNCTION")
    for prop in re.findall(r"^\s*(?:TObjectPtr|TArray<TObjectPtr)<[^;]*?(\w+)\s*(?:=|;)", inside, flags=re.M): complain(path, f"{name}::{prop} holds an object but isn't a UPROPERTY, so it could be garbage collected")

# Models and sounds named in the code have to be on disk.
content = here.parent.parent / "Content" / "FlightFromHell"
for call, folder, ext in ((r"(?:Dress|Place|Part|AddModel)", "Meshes", ".ffm"), (r"(?:MulticastSound|Play2D|Play|Loop|Say)", "Audio", ".wav")):
    for path in cpps:
        for m in re.finditer(rf"\b{call}\(", code := bare(text[path])):
            depth, end = 1, m.end()
            while depth and end < len(code): depth += (code[end] == "(") - (code[end] == ")"); end += 1
            for name in re.findall(r'TEXT\("([a-z][a-z_]*[a-z])"\)', code[m.end():end]):
                if not (content / folder / (name + ext)).exists(): complain(path, f"there is no {folder}/{name}{ext}")

# Which header each engine type needs before it can be used, not just named.
needs = {"UBoxComponent": "Components/BoxComponent.h", "USphereComponent": "Components/SphereComponent.h", "UCapsuleComponent": "Components/CapsuleComponent.h", "UStaticMeshComponent": "Components/StaticMeshComponent.h", "UTextRenderComponent": "Components/TextRenderComponent.h", "UAudioComponent": "Components/AudioComponent.h", "UCameraComponent": "Camera/CameraComponent.h", "USpringArmComponent": "GameFramework/SpringArmComponent.h", "UPhysicalMaterial": "PhysicalMaterials/PhysicalMaterial.h", "TActorIterator": "EngineUtils.h", "DOREPLIFETIME": "Net/UnrealNetwork.h", "UGameplayStatics": "Kismet/GameplayStatics.h", "GetWorld()->": "Engine/World.h", "GetCharacterMovement()->": "GameFramework/CharacterMovementComponent.h", "SButton)": "Widgets/Input/SButton.h", "SOverlay)": "Widgets/SOverlay.h", "SImage)": "Widgets/Images/SImage.h", "SBorder)": "Widgets/Layout/SBorder.h", "SBox)": "Widgets/Layout/SBox.h", "STextBlock)": "Widgets/Text/STextBlock.h", "SScrollBox)": "Widgets/Layout/SScrollBox.h", "ACameraActor": "Camera/CameraActor.h", "ULocalPlayer": "Engine/LocalPlayer.h", "GEngine": "Engine/Engine.h"}
by_name = {str(p.relative_to(source)): p for p in headers} | {p.name: p for p in headers if p.parent.name == "Core"}
def reach(path, seen):
    for inc in re.findall(r'#include\s+"([^"]+)"', text[path]):
        if inc in seen: continue
        seen.add(inc)
        if inc in by_name: reach(by_name[inc], seen)
        elif not inc.endswith(".generated.h"):
            shim = shims / inc; shim.parent.mkdir(parents=True, exist_ok=True)
            shim.write_text('#pragma once\n#include "FakeUnreal.h"\n')
    return seen
for path in cpps:
    if path.parent.name == "Core": continue
    seen, code = reach(path, set()), bare(text[path])
    for token, header in needs.items():
        if token in code and header not in seen: complain(path, f"uses {token.rstrip(')')} without including {header}")

flags = ["-std=c++20", "-Wall", "-Wextra", "-Wshadow", "-Wno-unused-parameter", "-Wno-mismatched-tags", "-Wno-undefined-inline", "-Wno-undefined-var-template", "-Wno-unused-value", "-Wno-unused-variable", "-Wno-unevaluated-expression", "-Wno-inaccessible-base", "-Wno-return-stack-address", "-Wno-invalid-offsetof", "-Wno-null-dereference", "-Wno-unused-local-typedef", "-ferror-limit=60"]
paths = [f"-I{p}" for p in (source, source / "Core", gen, here, shims)]
def build(path):
    obj = out / (path.stem + ".o")
    r = subprocess.run(["clang++", *flags, *paths, "-c", str(path), "-o", str(obj)], capture_output=True, text=True)
    return path, r.returncode, r.stderr, obj
with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool: results = list(pool.map(build, cpps + [gen / "Generated.cpp"]))
bad = [r for r in results if r[1] or r[2].strip()]
for path, code, err, _ in bad: print(err)
if not any(r[1] for r in results):
    # Everything ours that is called has to exist somewhere.
    symbols = subprocess.run(["nm", "-C", *[str(r[3]) for r in results]], capture_output=True, text=True).stdout
    defined = set(re.findall(r"^[0-9a-f]+ [A-Za-z] (.+)$", symbols, flags=re.M))
    for s in sorted(set(re.findall(r"^\s+U (.+)$", symbols, flags=re.M)) - defined):
        # Names that start with one of our types and a space are engine templates returning it.
        if re.match(r"(typeinfo for |vtable for )?((ALP|ULP|ILP|SLP|FLP|ELP)\w*::|FFStyle::|ff::)[^ (]*(\(|$)", s) and "::FArguments::" not in s: problems.append(f"used but never defined: {s}")
print("\n".join(problems))
print(f"{len(results)} files, {len(classes)} Unreal classes: {len(bad)} with compiler complaints, {len(problems)} lint complaints")
sys.exit(bool(bad or problems))
