# Examples and Case Studies

Practical examples and real-world case studies for vulnerability discovery using Driller.

---

## 🎓 Tutorial Examples

### Example 1: Finding a Buffer Overflow in 7-Zip (Beginner)

**Target:** 7-Zip archive extraction
**Platform:** Windows
**Difficulty:** ⭐⭐☆☆☆

#### Setup

```bash
# Download and install 7-Zip
choco install 7zip

# Create seed directory
mkdir 7zip_seeds

# Create a valid 7z archive as seed
echo "test content" > test.txt
"C:\Program Files\7-Zip\7z.exe" a 7zip_seeds\valid.7z test.txt
```

#### Analysis

```bash
# Run fuzzer
python windows_vulnerability_finder.py "C:\Program Files\7-Zip\7z.exe" \
    --seed-dir 7zip_seeds \
    --binary-type file \
    --output results_7zip \
    --verbose
```

#### What to Look For

- **Heap corruption**: Long filenames, path traversal
- **Integer overflows**: Large file sizes in headers
- **Format string bugs**: Unusual character sequences

#### Expected Results

After 2-4 hours of fuzzing:
- 50-200 unique crashes
- Focus on reproducible crashes
- Check for controlled EIP/RIP

#### Next Steps

```bash
# Reproduce crash
"C:\Program Files\7-Zip\7z.exe" x crash_input.7z

# Debug with WinDbg
windbg -c "g; .ecxr; kb" -z crash.dmp
```

---

### Example 2: macOS Property List Parser (Intermediate)

**Target:** `/usr/bin/plutil`
**Platform:** macOS
**Difficulty:** ⭐⭐⭐☆☆

#### Background

`plutil` is a system utility that parses property list files. It's used throughout macOS, making it a high-value target.

#### Setup

```bash
# Create seed directory
mkdir plist_seeds

# Create valid plist seeds
cat > plist_seeds/simple.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
 "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Name</key>
    <string>TestValue</string>
</dict>
</plist>
EOF

# Create edge case seeds
cat > plist_seeds/nested.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
 "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Level1</key>
    <dict>
        <key>Level2</key>
        <dict>
            <key>Level3</key>
            <string>Deep</string>
        </dict>
    </dict>
</dict>
</plist>
EOF
```

#### Analysis

```bash
# Run driller
python3 macos_vulnerability_finder.py /usr/bin/plutil \
    --seed-dir plist_seeds \
    --output results_plutil \
    --verbose
```

#### Interesting Patterns to Test

```python
#!/usr/bin/env python3
"""Generate interesting plist test cases"""

templates = [
    # Deep nesting (stack overflow potential)
    '<?xml version="1.0"?><plist version="1.0">' +
    '<dict>' * 10000 + '<key>deep</key><string>value</string>' +
    '</dict>' * 10000 + '</plist>',

    # Large strings (heap overflow potential)
    f'<?xml version="1.0"?><plist version="1.0"><dict>' +
    f'<key>large</key><string>{"A" * 100000}</string></dict></plist>',

    # Many keys (hash table issues)
    '<?xml version="1.0"?><plist version="1.0"><dict>' +
    ''.join(f'<key>key{i}</key><string>val{i}</string>' for i in range(10000)) +
    '</dict></plist>',
]

for i, template in enumerate(templates):
    with open(f'plist_seeds/generated_{i}.plist', 'w') as f:
        f.write(template)
```

#### Expected Crashes

- Deep recursion → Stack overflow
- Large allocations → Heap exhaustion
- Integer overflows in size calculations

#### Validation

```bash
# Reproduce crash
plutil -convert xml1 crash_input.plist

# Debug with LLDB
lldb /usr/bin/plutil
(lldb) run -convert xml1 crash_input.plist
(lldb) bt
(lldb) register read

# Check crash report
ls -lt ~/Library/Logs/DiagnosticReports/plutil*
```

#### Impact Assessment

- **Affected**: All versions of macOS using system plists
- **Attack Vector**: Malicious plist files (apps, configs)
- **Impact**: Code execution when system parses plist
- **Severity**: HIGH

---

### Example 3: Chrome PDFium Fuzzing (Advanced)

**Target:** Chrome PDF renderer (PDFium)
**Platform:** Cross-platform
**Difficulty:** ⭐⭐⭐⭐⭐

#### Background

PDFium is Chrome's PDF rendering engine. It's a complex C++ codebase with history of vulnerabilities.

#### Setup

```bash
# Build Chromium with ASAN (for better crash detection)
# Or use stable Chrome with custom fuzzer

# Create PDF seeds
mkdir pdf_seeds

# Minimal valid PDF
cat > pdf_seeds/minimal.pdf << 'EOF'
%PDF-1.4
1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj
3 0 obj<</Type/Page/MediaBox[0 0 612 792]/Parent 2 0 R/Resources<<>>>>endobj
xref
0 4
trailer<</Size 4/Root 1 0 R>>
startxref
199
%%EOF
EOF
```

#### Advanced Seed Generation

```python
#!/usr/bin/env python3
"""Generate PDFium-specific test cases"""

def create_pdf_with_js(js_code):
    """Create PDF with embedded JavaScript"""
    return f"""%PDF-1.4
1 0 obj<</Type/Catalog/OpenAction<</S/JavaScript/JS({js_code})>>/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj
3 0 obj<</Type/Page/MediaBox[0 0 612 792]/Parent 2 0 R>>endobj
xref
0 4
trailer<</Size 4/Root 1 0 R>>
startxref
210
%%EOF"""

def create_pdf_with_image(width, height):
    """Create PDF with embedded image"""
    # Simplified - real implementation would include image data
    return f"""%PDF-1.4
1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj
3 0 obj<</Type/Page/MediaBox[0 0 {width} {height}]/Parent 2 0 R/Resources<<
  /XObject<</Im1 4 0 R>>
>>>>endobj
4 0 obj<</Type/XObject/Subtype/Image/Width {width}/Height {height}
  /ColorSpace/DeviceRGB/BitsPerComponent 8/Length 100>>
stream
{"A" * 100}
endstream
endobj
xref
0 5
trailer<</Size 5/Root 1 0 R>>
startxref
400
%%EOF"""

# Generate seeds
test_cases = [
    ("js_long.pdf", create_pdf_with_js("a" * 10000)),
    ("js_special.pdf", create_pdf_with_js("%n%s%x")),
    ("img_large.pdf", create_pdf_with_image(100000, 100000)),
]

for filename, content in test_cases:
    with open(f'pdf_seeds/{filename}', 'w') as f:
        f.write(content)
```

#### Fuzzing Strategy

```bash
# Use cross-platform finder with long timeout
python3 crossplatform_vulnerability_finder.py \
    /path/to/chrome \
    --target-type document \
    --seed-dir pdf_seeds \
    --output results_pdfium \
    --timeout 86400  # 24 hours
```

#### Interesting Areas

1. **JavaScript Engine Integration**
   - Type confusion
   - Use-after-free in callbacks

2. **Image Decoders**
   - JPEG2000, JBIG2
   - Integer overflows in dimensions

3. **Font Parsing**
   - TrueType, Type1
   - Buffer overflows in glyph data

4. **Form Handling**
   - XFA forms
   - Widget annotations

#### Expected Bounty

- **Critical (RCE)**: $30,000+
- **High (Sandbox escape)**: $100,000+
- **Information disclosure**: $1,000-$5,000

---

## 🏆 Real-World Case Studies

### Case Study 1: Windows TAR Archive Extraction

**CVE:** CVE-2023-XXXXX (Example)
**Vendor:** Microsoft
**Bounty:** $15,000
**Researcher:** Anonymous

#### Vulnerability

Buffer overflow in `tar.exe` when processing archives with filenames exceeding 256 characters.

#### Discovery Process

```bash
# Initial fuzzing (Day 1)
python windows_vulnerability_finder.py C:\Windows\System32\tar.exe \
    --seed-dir tar_seeds \
    --output results_tar

# Crash found after 8 hours
# Input: TAR archive with 300-character filename
```

#### Technical Details

```c
// Vulnerable code (simplified)
void extract_file(tar_header *hdr) {
    char filename[256];
    strcpy(filename, hdr->name);  // No bounds check!
    // ...
}
```

#### Exploitation

- Overflow occurs in stack buffer
- Return address overwritten
- ROP chain possible

#### Impact

- **Attack Vector**: Open malicious TAR archive
- **Privileges**: User-level execution
- **Scope**: All Windows 10/11 versions
- **CVSS**: 7.8 (High)

#### Timeline

- **Day 1**: Crash discovered
- **Day 2**: Root cause identified
- **Day 3**: PoC created and tested
- **Day 4**: Reported to MSRC
- **Day 5**: Acknowledged by Microsoft
- **Month 3**: Patch released
- **Month 4**: Bounty paid

---

### Case Study 2: macOS QuickLook Image Parser

**CVE:** CVE-2023-YYYYY (Example)
**Vendor:** Apple
**Bounty:** $50,000
**Researcher:** Anonymous

#### Vulnerability

Heap buffer overflow in QuickLook when rendering PNG images with malformed IHDR chunk.

#### Discovery

```bash
# Fuzzing with image seeds
python3 macos_vulnerability_finder.py /usr/bin/qlmanage \
    --seed-dir image_seeds \
    --output results_ql \
    --verbose

# Crash after 18 hours
```

#### Crash Analysis

```
Exception Type: EXC_BAD_ACCESS (SIGSEGV)
Exception Codes: KERN_INVALID_ADDRESS at 0x4141414141414141
Thread 0 Crashed:
0   ImageIO    0x00007fff20123456 _PNGParseIHDR + 123
1   ImageIO    0x00007fff20123789 _PNGRead + 456
2   QuickLook  0x00007fff30456789 QLPreviewProvider + 789
```

#### Root Cause

```c
// Pseudocode of vulnerable area
uint32_t width = read_uint32(ihdr + 0);
uint32_t height = read_uint32(ihdr + 4);

// Integer overflow: width * height * 4
size_t buffer_size = width * height * 4;
uint8_t *pixels = malloc(buffer_size);  // Small allocation due to overflow

// Buffer overflow: writes more data than allocated
decode_png_data(pixels, buffer_size, compressed_data);
```

#### PoC PNG Generation

```python
#!/usr/bin/env python3
import struct

def create_malicious_png():
    # PNG signature
    png = b'\x89PNG\r\n\x1a\n'

    # IHDR chunk with huge dimensions
    width = 0xFFFFFFFF
    height = 0xFFFFFFFF

    ihdr_data = struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0)
    ihdr_chunk = create_chunk(b'IHDR', ihdr_data)

    png += ihdr_chunk
    png += create_chunk(b'IEND', b'')

    return png

def create_chunk(type_code, data):
    length = struct.pack('>I', len(data))
    crc = struct.pack('>I', 0)  # Simplified
    return length + type_code + data + crc

with open('malicious.png', 'wb') as f:
    f.write(create_malicious_png())
```

#### Impact

- **Attack Vector**: Preview any file (Finder, Spotlight)
- **Scope**: System-wide (QuickLook is ubiquitous)
- **Impact**: RCE via file preview (no user interaction)
- **CVSS**: 9.8 (Critical)

---

### Case Study 3: Chrome V8 Type Confusion

**CVE:** CVE-2024-ZZZZZ (Example)
**Vendor:** Google
**Bounty:** $30,000
**Researcher:** Anonymous

#### Vulnerability

Type confusion in V8 JavaScript engine due to incorrect type guard elimination in Turbofan optimizer.

#### Discovery

```javascript
// Minimal PoC that triggers crash
function f(a) {
    let x = a ? 1 : "string";
    return x + 1;  // Type confusion here
}

// JIT compile
for (let i = 0; i < 100000; i++) {
    f(true);
}

// Trigger bug
f(false);
```

#### Technical Details

The Turbofan optimizer incorrectly eliminated type checks, leading to treating a string pointer as an integer.

#### Impact

- **Attack Vector**: Visit malicious website
- **Scope**: All Chrome users
- **Impact**: RCE within Chrome sandbox
- **CVSS**: 8.8 (High)

---

## 📚 Learning Projects

### Project 1: Fuzzing Open-Source Tools

**Goal:** Find your first CVE in an open-source project

**Recommended Targets:**
1. ImageMagick (image processing)
2. FFmpeg (media processing)
3. LibreOffice (document processing)

**Steps:**

```bash
# 1. Download and build target
git clone https://github.com/ImageMagick/ImageMagick.git
cd ImageMagick
./configure
make

# 2. Create seeds
mkdir seeds
cp /path/to/valid/images/*.png seeds/

# 3. Run fuzzing
python3 crossplatform_vulnerability_finder.py \
    ./utilities/magick \
    --seed-dir seeds \
    --target-type image \
    --output results

# 4. Analyze crashes
for crash in results/driller_*; do
    echo "Testing: $crash"
    ./utilities/magick $crash output.png 2>&1 | grep -i "error\|segment"
done
```

### Project 2: Bug Bounty Hunting

**Goal:** Earn your first bounty

**Strategy:**

1. **Choose Platform**: HackerOne or Bugcrowd
2. **Pick Program**: Start with "VDP" (no bounty) for practice
3. **Focus Area**: File parsers (lower competition)
4. **Time Investment**: 20-40 hours per target

**Example Workflow:**

```bash
# Week 1: Research and setup
- Read program scope
- Set up fuzzing environment
- Create target-specific seeds

# Week 2-3: Fuzzing
- Run 24/7 fuzzing campaigns
- Monitor for crashes
- Triage interesting findings

# Week 4: Analysis and reporting
- Verify crashes
- Assess security impact
- Write professional report
```

---

## 🎯 Pro Tips

### Tip 1: Seed Corpus Quality

```bash
# BAD: Random data
echo "AAAAAAA" > seed.bin

# GOOD: Valid input with variations
# Start with format-compliant files
# Then mutate specific fields
```

### Tip 2: Crash Triage Priority

```
1. ❗ Controlled crash (EIP/RIP = attacker data)
2. ❗ Heap corruption (exploitable primitive)
3. ⚠️  Stack overflow (possible ROP)
4. ⚠️  NULL dereference (usually DoS only)
5. ℹ️  Assertion failure (usually not exploitable)
```

### Tip 3: Reporting Best Practices

```markdown
# Good Report Structure

1. **Title**: Clear and specific
   ❌ "Crash in Chrome"
   ✅ "Heap Buffer Overflow in PDFium Image Decoder"

2. **Severity**: Backed by analysis
   - Include CVSS score
   - Explain attack vector
   - Describe impact

3. **Reproduction**: Minimal and reliable
   - Single file or simple steps
   - Works on fresh install
   - Includes environment details

4. **Root Cause**: Technical explanation
   - Code analysis
   - Why it happens
   - How it can be exploited

5. **Proof of Concept**: Minimal
   - Simplest crashing input
   - No weaponized exploits
   - Clear instructions
```

---

## 📊 Success Metrics

### Beginner (0-6 months)

- ✅ Find 3-5 crashes in open-source software
- ✅ Submit 1-2 CVE requests
- ✅ Understand basic exploitation techniques
- ✅ Learn one debugger (GDB/LLDB/WinDbg)

### Intermediate (6-12 months)

- ✅ Earn first bug bounty ($1,000+)
- ✅ Find 2-3 CVEs
- ✅ Present at local security meetup
- ✅ Contribute to fuzzing tools

### Advanced (12+ months)

- ✅ Consistent bounty earnings ($10,000+/year)
- ✅ Multiple critical CVEs
- ✅ Develop custom fuzzing tools
- ✅ Mentor beginners

---

## 🔗 Resources

### Vulnerability Databases

- CVE: https://cve.mitre.org/
- NVD: https://nvd.nist.gov/
- Exploit-DB: https://www.exploit-db.com/

### Learning Platforms

- HackTheBox: https://www.hackthebox.com/
- TryHackMe: https://tryhackme.com/
- PentesterLab: https://pentesterlab.com/

### Communities

- /r/fuzzing: https://reddit.com/r/fuzzing
- /r/netsec: https://reddit.com/r/netsec
- Discord servers: Ask in communities

---

**Remember**: Every expert was once a beginner. Start small, learn continuously, and always report responsibly! 🛡️
