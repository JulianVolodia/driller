# Cross-Platform Security Research Guide

Comprehensive guide for finding and reporting vulnerabilities across Windows, macOS, and Linux using Driller.

---

## 🌍 Platform Support

This toolkit supports vulnerability research on:

- **Windows** (10/11): PE executables (.exe, .dll) with WinAFL
- **macOS** (10.15+): Mach-O binaries with AFL++
- **Linux**: ELF binaries with AFL

---

## 🚀 Quick Start by Platform

### Windows Setup

```powershell
# Run as Administrator
Set-ExecutionPolicy Bypass -Scope Process -Force
.\setup_windows.ps1

# Activate virtual environment
.\.driller-venv\Scripts\Activate.ps1

# Test installation
python -c "import driller; print('Ready')"
```

### macOS Setup

```bash
chmod +x setup_macos.sh
./setup_macos.sh

# Activate virtual environment
source ~/.driller-venv/bin/activate

# Test installation
python3 -c "import driller; print('Ready')"
```

### Linux Setup

```bash
# Ubuntu/Debian
sudo apt update
sudo apt install -y python3-pip python3-venv afl++ cmake libffi-dev redis

# Create virtual environment
python3 -m venv ~/.driller-venv
source ~/.driller-venv/bin/activate

# Install driller
pip install -r requirements.txt
pip install -e .
```

---

## 🎯 Target Selection by Company

### Microsoft Products (Windows)

#### System Binaries
```
C:\Windows\System32\
├── notepad.exe          # Text editor
├── calc.exe             # Calculator
├── mspaint.exe          # Paint
├── wordpad.exe          # Rich text editor
├── tar.exe              # Archive tool
└── curl.exe             # HTTP client
```

#### Common Applications
```
C:\Program Files\
├── Microsoft Office\
├── Microsoft Edge\
├── Windows Media Player\
└── PowerShell\
```

#### Developer Tools
```
- Visual Studio Code
- WSL (Windows Subsystem for Linux) utilities
- .NET SDK tools
```

**Analysis Example:**
```bash
python windows_vulnerability_finder.py "C:\Windows\System32\tar.exe" \
    --binary-type file \
    --seed-dir ./archive_seeds \
    --output ./results_tar
```

### Apple Products (macOS)

#### System Utilities
```
/usr/bin/
├── tar                  # Archive management
├── zip/unzip           # ZIP compression
├── sips                # Image processing
├── plutil              # Property list utility
├── textutil            # Document conversion
├── afconvert           # Audio conversion
└── qlmanage            # QuickLook generator
```

#### Applications
```
/Applications/
├── Safari.app
├── Mail.app
├── TextEdit.app
├── Preview.app
└── QuickTime Player.app
```

#### System Frameworks
```
/System/Library/Frameworks/
- CoreGraphics.framework
- AVFoundation.framework
- ImageIO.framework
```

**Analysis Example:**
```bash
python3 macos_vulnerability_finder.py /usr/bin/plutil \
    --seed-dir ./plist_seeds \
    --output ./results_plutil \
    --verbose
```

### Google Products (Cross-Platform)

#### Chrome/Chromium
```
Windows: C:\Program Files\Google\Chrome\Application\chrome.exe
macOS: /Applications/Google Chrome.app/Contents/MacOS/Google Chrome
Linux: /usr/bin/google-chrome
```

#### Chrome Components
- PDFium (PDF renderer)
- V8 JavaScript engine
- Blink rendering engine
- WebRTC
- Media codecs

#### Analysis Strategy
```bash
# Focus on file format parsers
# PDF, images, video, audio, web formats

# Create specialized seeds
python3 crossplatform_vulnerability_finder.py <chrome_binary> \
    --target-type image \
    --seed-dir ./chrome_seeds
```

### Third-Party Software

#### Popular Targets

**Compression Tools:**
- 7-Zip: https://www.7-zip.org/
- WinRAR: https://www.rarlab.com/
- PeaZip: https://peazip.github.io/

**Media Players:**
- VLC: https://www.videolan.org/
- FFmpeg: https://ffmpeg.org/

**Development Tools:**
- Node.js
- Python interpreters
- Git for Windows

**Document Viewers:**
- Adobe Acrobat Reader
- Foxit Reader
- SumatraPDF

---

## 📋 Responsible Disclosure Guide

### Microsoft Security Response Center (MSRC)

**Submission Portal:** https://msrc.microsoft.com/report

**What to Report:**
- Windows OS vulnerabilities
- Microsoft applications (Office, Edge, etc.)
- Azure and cloud services
- Developer tools

**Bounty Program:**
- Windows: Up to $250,000
- Hyper-V: Up to $250,000
- Edge: Up to $30,000
- Office: Up to $15,000

**Report Template:**

```
Title: [Vulnerability Type] in [Product] [Version]

Product: Windows 11 Pro (Build 22621)
Component: C:\Windows\System32\example.exe
Vulnerability Type: Buffer Overflow

Description:
A buffer overflow vulnerability exists in the XYZ component when
processing malformed input files.

Steps to Reproduce:
1. Create input file with attached PoC
2. Execute: example.exe crash_input.bin
3. Observe crash with access violation

Impact:
Remote code execution with user privileges when processing
untrusted files.

Proof of Concept:
[Attach minimal crashing input]

Crash Details:
Exception Code: 0xC0000005 (Access Violation)
Faulting Address: 0x0000000000000000
```

**Response Time:**
- Acknowledgment: 24 hours
- Initial triage: 2-3 business days
- Resolution: 90 days typical

### Apple Security

**Submission Portal:** https://support.apple.com/en-us/HT201220

**Email:** product-security@apple.com

**What to Report:**
- macOS vulnerabilities
- iOS/iPadOS (if you have access)
- Safari browser
- Apple applications
- System frameworks

**Bounty Program:**
- Zero-click kernel code execution: Up to $2,000,000
- Zero-click remote code execution: Up to $1,000,000
- Unauthorized access to sensitive data: Up to $250,000

**Report Template:**

```
Subject: [SECURITY] Buffer Overflow in /usr/bin/plutil

Product: macOS Sonoma 14.1
Component: /usr/bin/plutil
Vulnerability Type: Heap Buffer Overflow

Description:
A heap buffer overflow occurs when plutil processes property list
files with deeply nested dictionaries.

Reproduction:
1. Create attached malformed.plist
2. Run: plutil -convert xml1 malformed.plist
3. Crash occurs with SIGSEGV

Technical Details:
- Crash address: 0x000000010abcdef0
- Register state: (from lldb output)
- Backtrace: (from crash report)

Impact:
Local code execution when processing untrusted plist files.
Affects system components that parse property lists.

Proof of Concept:
[Attached: malformed.plist]

Additional Information:
- Tested on Intel and Apple Silicon
- Reproducible on macOS 13.x and 14.x
```

### Google Vulnerability Reward Program (VRP)

**Submission Portal:** https://bughunters.google.com

**What to Report:**
- Chrome/Chromium vulnerabilities
- Google web applications
- Android (if applicable)
- Google Cloud Platform

**Bounty Tiers:**
- Critical: $5,000 - $133,337
- High: $3,000 - $15,000
- Medium: $1,000 - $5,000

**Chrome-Specific:**
- Sandbox escape: Up to $100,000
- Remote code execution: Up to $30,000
- Memory corruption: Up to $15,000

**Report Template:**

```
Title: Heap Buffer Overflow in Chrome PDF Viewer

Component: PDFium
Version: Chrome 120.0.6099.109
Platform: Windows 11 / macOS 14.1

Description:
A heap buffer overflow in PDFium's PDF parser when processing
PDF files with malformed stream objects.

Reproduction:
1. Open attached crash.pdf in Chrome
2. Crash occurs immediately
3. See attached crash dump

Root Cause:
Insufficient bounds checking in PDFium::StreamParser::ReadInlineImage()

Impact:
Remote code execution via malicious PDF file.
Chrome sandbox prevents full system compromise.

Proof of Concept:
[Attached: crash.pdf, crash_analysis.txt]

ASAN Output:
==1234==ERROR: AddressSanitizer: heap-buffer-overflow
...
```

### Mozilla (Firefox)

**Bugzilla:** https://bugzilla.mozilla.org/
**Security Group:** security@mozilla.org

**Report Template:**
```
Title: Use-After-Free in JavaScript Engine

Product: Firefox
Component: JavaScript Engine
Version: 121.0

Steps to Reproduce:
1. Open attached test.html in Firefox
2. Click trigger button
3. Crash occurs

Security Impact:
Remote code execution through malicious JavaScript
```

### Other Vendors

#### Adobe

- Portal: https://helpx.adobe.com/security/alertus.html
- Email: psirt@adobe.com
- Products: Acrobat, Reader, Creative Cloud

#### Oracle

- Portal: https://www.oracle.com/corporate/security-practices/assurance/vulnerability/reporting.html
- Products: Java, VirtualBox, MySQL

#### Linux Distributions

**Ubuntu:**
- Email: security@ubuntu.com
- Portal: https://ubuntu.com/security/disclosure-policy

**Red Hat:**
- Email: secalert@redhat.com
- Portal: https://access.redhat.com/security/team/contact/

**Debian:**
- Email: security@debian.org
- Portal: https://www.debian.org/security/

---

## 🔬 Analysis Workflow

### 1. Target Identification

```bash
# List potential targets on Windows
Get-ChildItem "C:\Program Files" -Recurse -Include *.exe | Select-Object FullName

# List on macOS
find /Applications -name "*.app" -maxdepth 2
find /usr/bin -type f -perm +111

# List on Linux
dpkg -L <package-name> | grep bin
```

### 2. Initial Analysis

```bash
# Cross-platform binary analysis
python3 crossplatform_vulnerability_finder.py <binary> \
    --create-seeds-only \
    --target-type <type>
```

### 3. Fuzzing Campaign

```bash
# Run platform-specific finder
# Windows:
python windows_vulnerability_finder.py target.exe --mode hybrid

# macOS:
python3 macos_vulnerability_finder.py target --mode afl-driller

# Linux/Cross-platform:
python3 crossplatform_vulnerability_finder.py target --verbose
```

### 4. Crash Triage

**Windows (WinDbg):**
```
# Open crash dump
windbg -z crash.dmp

# Commands
!analyze -v        # Automatic analysis
kb                 # Stack trace
r                  # Registers
!exploitable       # Security assessment
```

**macOS (LLDB):**
```bash
# Debug crash
lldb target_binary
(lldb) run < crash_input

# Commands
bt                 # Backtrace
register read      # View registers
memory read $rip   # Read at crash address
dis                # Disassemble
```

**Linux (GDB):**
```bash
# Debug with GDB
gdb target_binary
(gdb) run < crash_input

# Commands
bt                 # Backtrace
info registers     # Registers
x/20x $rsp        # Examine stack
disas             # Disassemble
```

### 5. Security Impact Assessment

**Questions to Answer:**
1. Can an attacker control execution flow?
2. Is the vulnerability remotely exploitable?
3. What privileges does exploitation require?
4. What data can be accessed/modified?
5. Can security boundaries be bypassed?

**Impact Ratings:**
- **Critical**: Remote code execution, privilege escalation
- **High**: Memory corruption, information disclosure (sensitive)
- **Medium**: DoS, logic errors
- **Low**: Minor information leaks

### 6. Report Preparation

**Required Information:**
1. Vulnerability description
2. Affected versions
3. Minimal reproduction steps
4. Proof-of-concept input
5. Crash analysis (registers, stack trace)
6. Security impact assessment
7. Suggested mitigation (optional)

---

## 📊 Target Database

### High-Value Targets by Category

#### File Format Parsers

| Format | Windows | macOS | Linux |
|--------|---------|-------|-------|
| PDF | Adobe Reader | Preview.app | evince |
| Images | GDI+, WIC | ImageIO | imagemagick |
| Archives | tar.exe, expand.exe | tar, unzip | tar, unrar |
| Office | MS Office | Pages, Numbers | LibreOffice |
| Media | Windows Media | QuickTime | ffmpeg, vlc |

#### Network Services

| Service | Windows | macOS | Linux |
|---------|---------|-------|-------|
| HTTP | IIS, http.sys | Apache | nginx, Apache |
| SSH | OpenSSH (Win10+) | OpenSSH | OpenSSH |
| SMB | smb.sys | smbfs | Samba |
| DNS | dns.exe | mDNSResponder | bind, dnsmasq |

#### System Components

| Component | Windows | macOS | Linux |
|-----------|---------|-------|-------|
| Graphics | GDI, DirectX | Quartz, Metal | X11, Wayland |
| Font | DirectWrite | Core Text | FreeType |
| Crypto | CryptoAPI | CommonCrypto | OpenSSL |
| XML | MSXML | libxml2 | libxml2 |

---

## 💡 Advanced Techniques

### Differential Fuzzing

Test the same functionality across platforms:

```bash
# Create identical seeds
mkdir seeds_universal

# Test Windows
python windows_vulnerability_finder.py windows_target.exe \
    --seed-dir seeds_universal

# Test macOS
python3 macos_vulnerability_finder.py macos_target \
    --seed-dir seeds_universal

# Compare results - differences may indicate bugs
```

### Grammar-Based Fuzzing

For structured inputs (XML, JSON, etc.):

```python
# Create grammar-aware seeds
import json

# Valid structure
base = {"version": "1.0", "data": {"items": []}}

# Mutations
seeds = [
    json.dumps(base),  # Valid
    json.dumps({"version": "x" * 1000}),  # Long string
    '{"version":[[[[[',  # Malformed
    json.dumps({"data": {"items": [{"nested": {}}] * 1000}}),  # Deep nesting
]

for i, seed in enumerate(seeds):
    with open(f'seeds/json_{i:03d}.json', 'w') as f:
        f.write(seed)
```

### Coverage-Guided Campaigns

Monitor coverage to ensure effective fuzzing:

```bash
# AFL++ with coverage tracking (macOS/Linux)
afl-fuzz -i seeds -o output -M fuzzer01 -- ./target @@

# Check coverage
afl-showmap -o coverage.map -- ./target input
```

---

## 🏆 Success Stories

### Example: CVE-2024-XXXXX - Windows Archive Handling

```
Product: Windows 11 tar.exe
Researcher: [Name]
Bounty: $15,000

Vulnerability: Buffer overflow when processing TAR archives
with overly long filenames (>256 characters).

Discovery Method:
- Driller + WinAFL hybrid fuzzing
- 48 hours of fuzzing time
- Seed: Minimal TAR with long filename

Impact: Remote code execution when extracting untrusted archives

Fix: Microsoft Patch Tuesday (3 months after report)
```

### Example: macOS QuickLook Parser Bug

```
Product: macOS 14.x qlmanage
Researcher: [Name]
Bounty: $25,000

Vulnerability: Heap overflow in QuickLook image preview generator
when processing malformed PNG with invalid IHDR chunk.

Discovery Method:
- AFL++ with driller callback
- Seed: Minimal valid PNG
- Found after 12 hours

Impact: Code execution when previewing files (Finder, Spotlight)

Fix: macOS security update
```

---

## ⚠️ Common Pitfalls

### 1. False Positives

Not all crashes are security bugs:

- **Assertion failures**: Usually not exploitable
- **NULL dereferences**: Often DoS only
- **Controlled crashes**: Intentional error handling

**Solution:** Analyze crash carefully before reporting

### 2. Known Issues

Check before reporting:

```bash
# Search existing CVEs
https://cve.mitre.org/cve/search_cve_list.html

# Check vendor security advisories
# Microsoft: https://msrc.microsoft.com/update-guide
# Apple: https://support.apple.com/en-us/HT201222
```

### 3. Duplicate Reports

- Search vendor bug trackers
- Check security mailing lists
- Review recent patches

---

## 📚 Additional Resources

### Learning Materials

- **Fuzzing Book**: https://www.fuzzingbook.org/
- **Nightmare**: https://guyinatuxedo.github.io/
- **Modern Binary Exploitation**: https://github.com/RPISEC/MBE

### Tools

- **WinAFL**: https://github.com/googleprojectzero/winafl
- **AFL++**: https://github.com/AFLplusplus/AFLplusplus
- **angr**: https://angr.io/
- **Ghidra**: https://ghidra-sre.org/
- **IDA Pro**: https://hex-rays.com/ida-pro/

### Communities

- **Google Project Zero**: https://googleprojectzero.blogspot.com/
- **r/netsec**: https://reddit.com/r/netsec
- **HackerOne**: https://hackerone.com/
- **Bugcrowd**: https://bugcrowd.com/

---

## ⚖️ Legal and Ethical Guidelines

### ✅ AUTHORIZED

- Your own software
- Open-source projects
- Bug bounty programs
- Vendor with written permission
- Isolated test environments

### ❌ UNAUTHORIZED

- Production systems without permission
- Reverse engineering DRM
- Violation of ToS/EULA
- Public disclosure without vendor consent
- Malicious intent

### Best Practices

1. **Always test in isolated environment**
2. **Never test production systems**
3. **Follow responsible disclosure**
4. **Respect vendor timelines**
5. **Keep PoCs confidential**
6. **Credit other researchers**

---

## 🎯 Summary

You now have:

✅ Cross-platform vulnerability discovery tools
✅ Platform-specific setup scripts (Windows, macOS, Linux)
✅ Reporting templates for major vendors
✅ Target database for popular software
✅ Advanced fuzzing techniques
✅ Legal and ethical guidelines

**Remember:** Security research is about making systems safer for everyone. Report responsibly, respect timelines, and help build a more secure digital world. 🛡️

---

**Questions or Issues?**

- GitHub Issues: https://github.com/shellphish/driller/issues
- Driller Paper: https://www.cs.ucsb.edu/~vigna/publications/2016_NDSS_Driller.pdf
- angr Documentation: https://docs.angr.io/
