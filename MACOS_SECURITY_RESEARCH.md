# macOS Security Research with Driller

This guide explains how to use Driller for security vulnerability research on macOS binaries.

## 🚨 Legal and Ethical Considerations

**IMPORTANT**: Only test software you own or have explicit permission to test.

### Responsible Disclosure to Apple

If you discover a vulnerability in Apple software:

1. **DO NOT** publicly disclose the vulnerability
2. **DO** report it to Apple Security: https://support.apple.com/en-us/HT201220
3. **DO** wait for Apple's response before any disclosure
4. **DO** consider Apple's bug bounty program: https://security.apple.com

### Scope of Testing

**Recommended targets for security research:**
- Your own applications
- Open-source software you've compiled
- Third-party software with permission
- Apple software (report responsibly)

**NOT recommended:**
- System-critical binaries (may crash your system)
- Code-signed binaries you don't own
- DRM-protected software

---

## 🔧 Setup

### Installation

```bash
# Clone the repository
git clone https://github.com/shellphish/driller.git
cd driller

# Run the macOS setup script
chmod +x setup_macos.sh
./setup_macos.sh

# Activate the virtual environment
source ~/.driller-venv/bin/activate
```

### Verify Installation

```bash
# Test Python imports
python3 -c "import driller; import angr; print('✓ Driller ready')"

# Check AFL++
afl-fuzz -h | head -1

# Check QEMU
qemu-system-x86_64 --version
```

---

## 🎯 Finding Vulnerabilities in macOS Binaries

### Quick Start Example

```bash
# Create seed directory
mkdir -p seeds
echo "test" > seeds/seed1
echo "AAAA" > seeds/seed2

# Run analysis on a target binary
python3 macos_vulnerability_finder.py /path/to/binary \
    --seed-dir ./seeds \
    --output ./results \
    --verbose
```

### Target Selection Strategy

#### 1. Command-Line Tools

macOS ships with many command-line utilities that parse complex inputs:

```bash
# Example targets in /usr/bin and /usr/local/bin
/usr/bin/tar        # Archive parsing
/usr/bin/unzip      # ZIP file parsing
/usr/bin/ssh        # Network protocol
/usr/bin/curl       # HTTP client
/usr/bin/grep       # Pattern matching
/usr/bin/sed        # Text processing
```

#### 2. File Format Parsers

Look for binaries that parse structured file formats:

```bash
# Image parsers
/usr/bin/sips       # Image processing
/usr/bin/qlmanage   # QuickLook

# Document parsers
/usr/bin/textutil   # Document conversion
/usr/bin/plutil     # Property list utility

# Media parsers
/usr/bin/afconvert  # Audio conversion
/usr/bin/ffmpeg     # If installed via Homebrew
```

#### 3. Network Services

Test network-facing services (requires proper setup):

```bash
# Homebrew-installed services
/usr/local/bin/nginx
/usr/local/bin/httpd
/usr/local/sbin/mosquitto
```

---

## 📊 Understanding Driller Output

### What to Look For

1. **Crashes**: Segmentation faults, assertion failures
2. **Hangs**: Infinite loops, excessive resource consumption
3. **Memory Issues**: Use-after-free, buffer overflows
4. **Logic Errors**: Unexpected state transitions

### Interpreting Results

```bash
# After running driller, check the output directory
ls -la results/

# Look for crash indicators in logs
grep -i "crash\|segfault\|assertion" driller.log

# Analyze generated inputs
hexdump -C results/driller_seed1_0000
```

---

## 🔬 Advanced Techniques

### 1. Custom Seed Generation

Create targeted seed files for specific input types:

```python
#!/usr/bin/env python3
"""Generate seeds for PDF fuzzing"""

# Minimal PDF
pdf_seed = b"""%PDF-1.4
1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj
3 0 obj<</Type/Page/MediaBox[0 0 612 792]/Parent 2 0 R/Resources<<>>>>endobj
xref
0 4
trailer<</Size 4/Root 1 0 R>>
startxref
199
%%EOF"""

with open('seeds/minimal.pdf', 'wb') as f:
    f.write(pdf_seed)
```

### 2. Using Driller Programmatically

```python
import driller
import sys

binary_path = "/path/to/target"
seed_input = b"test"
bitmap = b"\xff" * 65535  # All transitions interesting

# Initialize driller
d = driller.Driller(binary_path, seed_input, bitmap)

# Run symbolic execution
try:
    new_inputs = d.drill()
    print(f"Generated {len(new_inputs)} new inputs")

    for i, inp in enumerate(new_inputs):
        with open(f"output_{i}.bin", 'wb') as f:
            f.write(inp)

except Exception as e:
    print(f"Potential crash: {e}")
    # Investigate further
```

### 3. Integration with AFL++ for Deep Fuzzing

```bash
# Create AFL output directory
mkdir -p afl_output

# Run AFL++ in persistent mode
afl-fuzz -i seeds -o afl_output -m none -- /path/to/binary @@

# In another terminal, monitor and invoke driller when stuck
python3 -c "
from driller.local_callback import LocalCallback
import time

callback = LocalCallback(num_workers=4)

while True:
    # Check AFL stats
    with open('afl_output/fuzzer_stats') as f:
        stats = dict(line.strip().split(':', 1) for line in f if ':' in line)

    if int(stats.get('pending_favs', 1).strip()) == 0:
        print('AFL stuck, invoking driller...')
        # Drill queue items
        # (implement drilling logic here)

    time.sleep(60)
"
```

---

## 🐛 Specific macOS Vulnerability Patterns

### Common Bug Classes to Look For

#### 1. **Path Traversal**
```python
# Seed files for path traversal testing
seeds = [
    b"../../../etc/passwd",
    b"..\\..\\..\\windows\\system32",
    b"....//....//....//etc/passwd",
]
```

#### 2. **Format String Vulnerabilities**
```python
seeds = [
    b"%x%x%x%x",
    b"%s%s%s%s",
    b"%n%n%n%n",
]
```

#### 3. **Integer Overflows**
```python
seeds = [
    b"\xff\xff\xff\xff",  # -1 or MAX_INT
    b"\x00\x00\x00\x80",  # INT_MIN
]
```

#### 4. **Buffer Overflows**
```python
seeds = [
    b"A" * 256,
    b"A" * 1024,
    b"A" * 4096,
]
```

---

## 🔍 Analyzing Crashes

### Using macOS Crash Reports

```bash
# View recent crash reports
ls -lt ~/Library/Logs/DiagnosticReports/

# Analyze a crash
cat ~/Library/Logs/DiagnosticReports/target_binary*.crash

# Look for:
# - Exception Type (EXC_BAD_ACCESS = memory corruption)
# - Crashing Thread backtrace
# - Register states
```

### Using LLDB for Debugging

```bash
# Reproduce crash with LLDB
lldb /path/to/binary

# In LLDB:
(lldb) run < crashing_input.bin
(lldb) bt  # Backtrace
(lldb) register read  # Check registers
(lldb) memory read $rip  # Check instruction pointer
(lldb) disassemble  # Disassemble around crash
```

### Using angr for Analysis

```python
import angr

# Load the binary
project = angr.Project('/path/to/binary', auto_load_libs=False)

# Create symbolic state with crashing input
state = project.factory.entry_state(stdin=angr.SimFile)

# Explore to crash point
simgr = project.factory.simulation_manager(state)
simgr.explore(find=lambda s: s.satisfiable())

# Analyze constraints at crash
if simgr.found:
    crash_state = simgr.found[0]
    print(crash_state.solver.constraints)
```

---

## 📈 Performance Optimization

### Resource Allocation

```bash
# Limit CPU cores for driller workers
export DRILLER_WORKERS=4

# Adjust memory limits
ulimit -v 8388608  # 8GB virtual memory

# Set timeout for symbolic execution
export DRILLER_TIMEOUT=600  # 10 minutes
```

### Parallel Processing

```python
from multiprocessing import Pool
import driller

def drill_seed(seed_file):
    with open(seed_file, 'rb') as f:
        seed = f.read()

    d = driller.Driller(binary_path, seed, bitmap)
    return d.drill()

# Process seeds in parallel
with Pool(4) as pool:
    results = pool.map(drill_seed, seed_files)
```

---

## 🎓 Case Studies

### Example 1: Finding a Buffer Overflow in a Custom Parser

```bash
# Target: Custom JSON parser
binary="/usr/local/bin/custom_json_parser"

# Create malformed JSON seeds
echo '{"key": "value"}' > seeds/valid.json
echo '{"key": ' > seeds/truncated.json
python3 -c "print('{\"key\": \"' + 'A'*10000 + '\"}')" > seeds/long.json

# Run driller
python3 macos_vulnerability_finder.py $binary --seed-dir seeds

# Result: Found crash with deeply nested objects
```

### Example 2: Network Protocol Fuzzing

```python
# Create network traffic seeds from PCAPs
from driller.pcap import process_pcap

pcap_file = "capture.pcap"
seeds = process_pcap(pcap_file)

for i, seed in enumerate(seeds):
    with open(f'seeds/network_{i}.bin', 'wb') as f:
        f.write(seed)
```

---

## 📝 Reporting to Apple Security

### Information to Include

1. **Vulnerability Description**
   - Type of vulnerability (buffer overflow, use-after-free, etc.)
   - Affected component and version
   - Attack vector and prerequisites

2. **Proof of Concept**
   - Minimal crashing input
   - Steps to reproduce
   - Expected vs actual behavior

3. **Impact Assessment**
   - Potential for exploitation
   - Affected users/systems
   - Severity rating

4. **Supporting Materials**
   - Crash logs
   - LLDB traces
   - Analysis notes

### Template Report

```
Subject: [Security] Buffer Overflow in /usr/bin/example_tool

Description:
A buffer overflow vulnerability exists in /usr/bin/example_tool when
processing malformed input files.

Affected Versions:
- macOS 14.x (Sonoma)
- Component version: x.x.x

Reproduction Steps:
1. Create input file with content: [provide minimal PoC]
2. Run: /usr/bin/example_tool input_file
3. Observe crash with SIGSEGV

Impact:
Local attacker could potentially execute arbitrary code with user privileges.

Proof of Concept:
[Attach minimal crashing input]

Crash Report:
[Attach relevant portions of crash log]

Credit:
[Your name/handle for recognition if fixed]
```

---

## 🔐 Best Practices

1. **Isolate Testing Environment**
   - Use a separate macOS VM or partition
   - Don't test on production systems

2. **Monitor System Health**
   - Watch for system instability
   - Check crash reports regularly

3. **Document Everything**
   - Keep detailed notes
   - Save all inputs that trigger interesting behavior

4. **Stay Within Scope**
   - Test only authorized targets
   - Respect Apple's security guidelines

5. **Keep Tools Updated**
   - Update angr, AFL++, and driller regularly
   - Follow security research best practices

---

## 🆘 Troubleshooting

### Common Issues

#### "TracerMisfollowError"
- **Cause**: Unsupported syscall or library function
- **Solution**: Use angr hooks or simplified environment

#### "Symbolic execution timeout"
- **Cause**: Path explosion
- **Solution**: Reduce timeout, use simpler seeds

#### "Cannot load binary"
- **Cause**: Code signing, wrong architecture
- **Solution**: Use `codesign --remove-signature` or compile from source

#### "No new inputs generated"
- **Cause**: AFL already explored paths
- **Solution**: Use different seed files, adjust fuzzing strategy

---

## 📚 Additional Resources

- **Driller Paper**: https://www.cs.ucsb.edu/~vigna/publications/2016_NDSS_Driller.pdf
- **angr Documentation**: https://docs.angr.io/
- **AFL++ Guide**: https://aflplus.plus/docs/
- **Apple Security**: https://support.apple.com/en-us/HT201220
- **Shellphish Blog**: https://shellphish.net/

---

## ⚖️ License and Disclaimer

This tool is for educational and authorized security research only. The authors
and contributors are not responsible for misuse or damage caused by this tool.
Always follow responsible disclosure practices and applicable laws.

**Remember**: With great power comes great responsibility. Use these tools to
make the ecosystem more secure, not to cause harm.
