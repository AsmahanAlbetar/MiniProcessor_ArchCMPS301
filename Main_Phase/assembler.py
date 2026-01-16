# ============================================
# COMPLETE ASSEMBLER FOR PHASE-1 ISA
# (With load-use NOP insertion for LDM/LDD/POP)
#
# RULES (exactly as you requested):
# - Treat LDM, LDD, and POP as "loads" that produce a register value late.
# - If a later instruction READS that produced register:
#     * if it is the DIRECT NEXT instruction  -> insert 2 NOPs
#     * if it is the 2nd instruction after it -> insert 1 NOP
# - Must track MULTIPLE outstanding loads (more than one can be alive).
#
# Notes:
# - DOES NOT change any opcode or register assignments.
# - Hazard detection is done in preprocess_hazards() only.
# ============================================

# ---------- OPCODES ----------
OPCODES = {
    "NOP":  0b000000,
    "HLT":  0b000001,
    "SETC": 0b000010,
    "NOT":  0b000011,
    "INC":  0b000100,
    "OUT":  0b000101,
    "IN":   0b000110,

    "MOV":  0b010000,
    "SWAP": 0b010001,

    "ADD":  0b010010,
    "SUB":  0b010011,
    "AND":  0b010100,

    "IADD": 0b010101,
    "ADDI": 0b010101,

    "PUSH": 0b100000,
    "POP":  0b100001,
    "LDM":  0b100010,
    "LDD":  0b100011,
    "STD":  0b100100,

    "JZ":   0b110000,
    "JN":   0b110001,
    "JC":   0b110010,
    "JMP":  0b110011,
    "CALL": 0b110100,

    "RET":  0b110101,
    "INT":  0b110110,
    "RTI":  0b110111,
}

# ---------- REGISTER ENCODING ----------
REGS = {f"R{i}": i for i in range(8)}

# ============================================
# HAZARD HELPERS
# ============================================

def get_load_dest(instr_parts):
    """
    Loads that PRODUCE a register value late (per your rule):
      - LDM Rdst, imm
      - LDD Rdst, off(Rx)
      - POP Rdst
    Returns produced register name like "R3" or None.
    """
    instr = instr_parts[0].upper()
    if instr in ("LDM", "LDD", "POP", "IN"):
        return instr_parts[1].upper()
    return None


def get_read_regs(instr_parts):
    """
    Returns the set of registers READ by the instruction.
    This is used to detect "load-use" RAW hazards.
    """
    instr = instr_parts[0].upper()
    regs = set()

    if instr in ("ADD", "SUB", "AND"):
        regs.add(instr_parts[2].upper())
        regs.add(instr_parts[3].upper())

    elif instr in ("IADD", "ADDI"):
        regs.add(instr_parts[2].upper())

    elif instr == "MOV":
        regs.add(instr_parts[2].upper())

    elif instr == "SWAP":
        regs.add(instr_parts[1].upper())
        regs.add(instr_parts[2].upper())

    elif instr in ("INC", "NOT"):
        regs.add(instr_parts[1].upper())

    elif instr in ("PUSH", "OUT"):
        regs.add(instr_parts[1].upper())

    elif instr == "LDD":
        # reads base register inside offset(base)
        token = instr_parts[2]
        if "(" in token and ")" in token:
            base = token[token.find("(")+1 : token.find(")")]
            regs.add(base.upper())

    elif instr == "STD":
        # reads value reg + base reg
        regs.add(instr_parts[1].upper())
        token = instr_parts[2]
        if "(" in token and ")" in token:
            base = token[token.find("(")+1 : token.find(")")]
            regs.add(base.upper())

    # POP does not read a GPR (destination is written), so nothing to add
    # LDM does not read a GPR (immediate), so nothing to add

    return regs


def _is_barrier_or_noninst(parts):
    """
    Barriers reset hazard tracking (you asked for sequential behavior only):
      - .ORG lines
      - raw data words like FF, 10, AAAA that are stored directly
    """
    if not parts:
        return True
    head = parts[0].upper()
    if head.startswith(".ORG"):
        return True
    if len(parts) == 1 and head not in OPCODES:
        return True
    return False


def preprocess_hazards(asm_iterable):
    """
    Implements your exact NOP rules for load-use hazards, tracking multiple outstanding loads.

    We keep a list of pending loads:
      pending = [{"reg": "R1", "gap": 0}, ...]
    where gap means:
      gap=0 -> current instruction is directly after the load
      gap=1 -> current instruction is 2nd instruction after the load
      gap>=2 -> hazard window is over -> drop it

    When current instruction reads a pending reg:
      gap=0 => insert 2 NOP
      gap=1 => insert 1 NOP

    Important: inserting NOPs also advances gaps of ALL pending loads.
    """
    processed_lines = []

    # list of dicts: {"reg": "R1", "gap": 0}
    pending_loads = []

    def age_pending_by_one():
        nonlocal pending_loads
        for x in pending_loads:
            x["gap"] += 1
        # drop anything older than gap>=2 (no longer needs stalls)
        pending_loads = [x for x in pending_loads if x["gap"] < 2]

    def insert_nops(n):
        for _ in range(n):
            processed_lines.append("NOP\n")
            # each inserted NOP consumes an instruction slot => ages pending loads
            age_pending_by_one()

    for raw in asm_iterable:
        line = raw.strip()

        # keep blank/comment lines as-is; do NOT age pending loads
        if not line or line.startswith("#"):
            processed_lines.append(raw)
            continue

        clean = line.split("#", 1)[0].strip()
        if not clean:
            processed_lines.append(raw)
            continue

        # handle barrier/directive or raw data -> flush pending loads
        parts = clean.replace(",", " ").split()
        if _is_barrier_or_noninst(parts):
            pending_loads = []
            processed_lines.append(raw)
            continue

        # --- hazard check BEFORE emitting this instruction ---
        reads = get_read_regs(parts)

        # Find the "most urgent" hazard among all pending loads that are read now.
        # Urgency: gap=0 needs 2 NOP, gap=1 needs 1 NOP.
        needed_nops = 0
        if reads:
            for ld in pending_loads:
                if ld["reg"] in reads:
                    if ld["gap"] == 0:
                        needed_nops = max(needed_nops, 2)
                    elif ld["gap"] == 1:
                        needed_nops = max(needed_nops, 1)

        if needed_nops > 0:
            insert_nops(needed_nops)
            # After inserting NOPs, re-evaluate is not needed because:
            # - you only wanted 2 or 1 NOP total at those positions
            # - inserted NOPs advance all pending loads

        # --- emit the real instruction ---
        processed_lines.append(raw)

        # One real instruction executed => age pending loads
        age_pending_by_one()

        # If THIS instruction is a load producer (LDM/LDD/POP), add it as new pending (gap=0)
        dest = get_load_dest(parts)
        if dest:
            pending_loads.append({"reg": dest, "gap": 0})

    return processed_lines


# ============================================
# NUMBER PARSER
# ============================================

def parse_num(s: str) -> int:
    s = s.strip()
    if all(c in "0123456789ABCDEFabcdef" for c in s):
        return int(s, 16)
    if s.lower().startswith("0x"):
        return int(s, 16)
    return int(s, 10)


# ============================================
# ASSEMBLER
# ============================================

def assemble_line(line: str) -> int:
    parts = line.replace(",", " ").split()
    instr = parts[0].upper()

    opcode = OPCODES[instr] << 26
    rd = rs1 = rs2 = imm = 0

    if instr in ("ADD", "SUB", "AND"):
        rd  = REGS[parts[1].upper()] << 23
        rs1 = REGS[parts[2].upper()] << 20
        rs2 = REGS[parts[3].upper()] << 17

    elif instr in ("INC", "NOT"):
        rd  = REGS[parts[1].upper()] << 23
        rs1 = rd

    elif instr == "MOV":
        rd  = REGS[parts[1].upper()] << 23
        rs1 = REGS[parts[2].upper()] << 20

    elif instr == "SWAP":
        rs1 = REGS[parts[1].upper()] << 20
        rs2 = REGS[parts[2].upper()] << 17

    elif instr in ("IADD", "ADDI"):
        rd  = REGS[parts[1].upper()] << 23
        rs1 = REGS[parts[2].upper()] << 20
        imm = parse_num(parts[3]) & 0xFFFF

    elif instr == "LDM":
        rd  = REGS[parts[1].upper()] << 23
        imm = parse_num(parts[2]) & 0xFFFF

    elif instr == "STD":
        rs1 = REGS[parts[1].upper()] << 20
        token = parts[2]
        if "(" in token:
            off, base = token.split("(")
            rs2 = REGS[base[:-1].upper()] << 17
            imm = parse_num(off) & 0xFFFF
        else:
            rs2 = REGS[parts[2].upper()] << 17
            imm = parse_num(parts[3]) & 0xFFFF

    elif instr == "LDD":
        rd = REGS[parts[1].upper()] << 23
        token = parts[2]
        if "(" in token:
            off, base = token.split("(")
            rs1 = REGS[base[:-1].upper()] << 20
            imm = parse_num(off) & 0xFFFF
        else:
            rs1 = REGS[parts[2].upper()] << 20
            imm = parse_num(parts[3]) & 0xFFFF

    elif instr in ("PUSH", "POP", "IN", "OUT"):
        rd = REGS[parts[1].upper()] << 23

    elif instr in ("JMP", "JZ", "JN", "JC", "CALL"):
        imm = parse_num(parts[1]) & 0xFFFF

    elif instr in ("RET", "RTI", "INT", "HLT", "NOP", "SETC"):
        pass

    else:
        raise ValueError(f"Unknown instruction: {instr}")

    return opcode | rd | rs1 | rs2 | imm


# ============================================
# MAIN
# ============================================

def main():
    memory = {}
    current_addr = 0

    with open("program.asm", "r") as asm:
        processed_lines = preprocess_hazards(asm)

    for raw in processed_lines:
        line = raw.strip()

        if not line or line.startswith("#"):
            continue

        if "#" in line:
            line = line.split("#", 1)[0].strip()
            if not line:
                continue

        if line.upper().startswith(".ORG"):
            current_addr = parse_num(line.split()[1])
            continue

        tokens = line.split()
        first = tokens[0].upper()
        if len(tokens) == 1 and first not in OPCODES:
            memory[current_addr] = parse_num(tokens[0]) & 0xFFFFFFFF
            current_addr += 1
            continue

        memory[current_addr] = assemble_line(line)
        current_addr += 1

    max_addr = max(memory.keys()) if memory else 0
    with open("program.mem", "w") as mem:
        for addr in range(max_addr + 1):
            mem.write(f"{memory.get(addr, 0):032b}\n")

    print("Assembly Complete → program.mem")


if __name__ == "__main__":
    main()