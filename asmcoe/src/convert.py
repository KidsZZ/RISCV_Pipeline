#!/usr/bin/env python3
import argparse
import os
import re
import shlex
import shutil
import subprocess
from pathlib import Path


TOOL_DIR = Path(__file__).resolve().parents[1]
DEFAULT_BUILD_DIR = TOOL_DIR / "build"
DEFAULT_OUT_DIR = TOOL_DIR / "out"
DEFAULT_LINKER_SCRIPT = Path(__file__).resolve().with_name("app.ld")


def parse_coe_words(content: str) -> list[int]:
    """从标准 COE 或每行一个机器码的文本中取出 32 位指令。"""
    words: list[int] = []

    for raw_line in content.splitlines():
        # COE 文件里常见 // 注释，先去掉，避免注释中的数字被误读。
        line = raw_line.split("//", 1)[0].strip()
        if not line:
            continue

        lower_line = line.lower()
        if lower_line.startswith("memory_initialization_radix"):
            continue
        if "memory_initialization_vector" in lower_line:
            line = line.split("=", 1)[1] if "=" in line else ""

        for token in re.findall(r"(?:0x)?[0-9a-fA-F]{1,8}", line):
            words.append(int(token, 16))

    return words


def write_coe_from_binary(binary: bytes, out_path: Path) -> None:
    """把小端二进制按 32 位指令写成 Vivado 可读的 COE。"""
    if len(binary) % 4 != 0:
        binary = binary + b"\x00" * (4 - len(binary) % 4)

    words = [
        int.from_bytes(binary[index : index + 4], "little")
        for index in range(0, len(binary), 4)
    ]

    lines = ["MEMORY_INITIALIZATION_RADIX=16;", "MEMORY_INITIALIZATION_VECTOR="]
    for index, word in enumerate(words):
        suffix = ";" if index == len(words) - 1 else ","
        lines.append(f"{word:08x}{suffix}")

    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def require_tool(name: str) -> str:
    """工具链缺失时直接失败，避免静默生成错误产物。"""
    path = shutil.which(name)
    if path is None:
        raise SystemExit(f"缺少外部工具: {name}")
    return path


def run_command(command: list[str]) -> None:
    print("+ " + " ".join(shlex.quote(item) for item in command))
    subprocess.run(command, check=True)


def run_command_to_file(command: list[str], out_path: Path) -> None:
    print("+ " + " ".join(shlex.quote(item) for item in command) + f" > {out_path}")
    with out_path.open("w", encoding="utf-8") as out_file:
        subprocess.run(command, check=True, stdout=out_file)


def coe_to_asm(input_path: Path, build_dir: Path, out_dir: Path, prefix: str) -> Path:
    """老师发的 COE -> 反汇编列表，统一输出为 .S。"""
    words = parse_coe_words(input_path.read_text(encoding="utf-8"))
    if not words:
        raise SystemExit(f"没有在 COE 中读到机器码: {input_path}")

    build_dir.mkdir(parents=True, exist_ok=True)
    out_dir.mkdir(parents=True, exist_ok=True)

    bin_path = build_dir / f"{input_path.stem}.bin"
    asm_path = out_dir / f"{input_path.stem}.S"
    binary = b"".join(word.to_bytes(4, "little") for word in words)
    bin_path.write_bytes(binary)

    objdump = require_tool(prefix + "objdump")
    objdump_arch = os.environ.get("OBJDUMP_ARCH", "riscv:rv32")
    run_command_to_file(
        [objdump, "-D", "-b", "binary", "-m", objdump_arch, "-M", "no-aliases", str(bin_path)],
        asm_path,
    )
    return asm_path


def asm_to_coe(input_path: Path, build_dir: Path, out_dir: Path, prefix: str) -> Path:
    """自己写的汇编 -> 可烧录 COE。"""
    build_dir.mkdir(parents=True, exist_ok=True)
    out_dir.mkdir(parents=True, exist_ok=True)

    obj_path = build_dir / f"{input_path.stem}.o"
    elf_path = build_dir / f"{input_path.stem}.elf"
    bin_path = build_dir / f"{input_path.stem}.bin"
    coe_path = out_dir / f"{input_path.stem}.coe"

    as_tool = require_tool(prefix + "as")
    ld_tool = require_tool(prefix + "ld")
    objcopy_tool = require_tool(prefix + "objcopy")

    asflags = shlex.split(os.environ.get("ASFLAGS", "-march=rv32i -mabi=ilp32"))
    ldflags = shlex.split(
        os.environ.get("LDFLAGS", f"-T {DEFAULT_LINKER_SCRIPT} -m elf32lriscv")
    )

    run_command([as_tool, *asflags, "-o", str(obj_path), str(input_path)])
    run_command([ld_tool, *ldflags, "-o", str(elf_path), str(obj_path)])
    run_command([objcopy_tool, "-O", "binary", str(elf_path), str(bin_path)])
    write_coe_from_binary(bin_path.read_bytes(), coe_path)
    return coe_path


def convert_file(input_file: str, build_dir: Path, out_dir: Path, prefix: str) -> Path:
    input_path = Path(input_file).expanduser().resolve()
    if not input_path.exists():
        raise SystemExit(f"输入文件不存在: {input_path}")

    suffix = input_path.suffix.lower()
    if suffix == ".coe":
        return coe_to_asm(input_path, build_dir, out_dir, prefix)
    if suffix in {".s", ".asm"}:
        return asm_to_coe(input_path, build_dir, out_dir, prefix)

    raise SystemExit("只支持 .S/.asm 汇编文件或 .coe 文件")


def main() -> None:
    parser = argparse.ArgumentParser(description="RISC-V 汇编/COE 双向转换工具")
    parser.add_argument("input_file", help="输入 .S/.asm/.coe 文件")
    parser.add_argument("--build-dir", type=Path, default=DEFAULT_BUILD_DIR)
    parser.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR)
    parser.add_argument(
        "--prefix",
        default=os.environ.get("RISCV_PREFIX", "riscv64-unknown-elf-"),
        help="RISC-V 工具链前缀",
    )
    args = parser.parse_args()

    out_path = convert_file(args.input_file, args.build_dir, args.out_dir, args.prefix)
    print(f"完成: {out_path}")


if __name__ == "__main__":
    main()
