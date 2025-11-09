# Driller macOS Quick Start Guide

Get started with Driller for security research on macOS in 5 minutes.

## Prerequisites

- macOS 10.15+ (Catalina or later)
- Command-line tools (Xcode CLI tools)
- Admin access for Homebrew installation

## Step 1: Install

```bash
# Make setup script executable
chmod +x setup_macos.sh

# Run installation (takes 10-15 minutes)
./setup_macos.sh

# Activate virtual environment
source ~/.driller-venv/bin/activate
```

## Step 2: Create Test Target

For learning, let's create a vulnerable test program:

```bash
# Create a simple vulnerable program
cat > vulnerable_test.c << 'EOF'
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

int main(int argc, char *argv[]) {
    char buffer[64];
    FILE *f;

    if (argc < 2) {
        printf("Usage: %s <input_file>\n", argv[0]);
        return 1;
    }

    f = fopen(argv[1], "r");
    if (!f) {
        perror("fopen");
        return 1;
    }

    // Vulnerable: no bounds checking!
    fgets(buffer, 1024, f);  // Can overflow 64-byte buffer

    if (strcmp(buffer, "secret\n") == 0) {
        printf("Secret found!\n");
    } else if (strstr(buffer, "CRASH") != NULL) {
        // Trigger a crash
        char *ptr = NULL;
        *ptr = 42;  // Segfault
    } else {
        printf("Processing: %s", buffer);
    }

    fclose(f);
    return 0;
}
EOF

# Compile without protections for testing
gcc -o vulnerable_test vulnerable_test.c -fno-stack-protector -z execstack -no-pie

echo "✓ Test binary created: ./vulnerable_test"
```

## Step 3: Create Seed Inputs

```bash
# Create seed directory
mkdir -p seeds

# Create basic seeds
echo "normal" > seeds/seed1.txt
echo "test" > seeds/seed2.txt
echo "AAAA" > seeds/seed3.txt

echo "✓ Created seed files in ./seeds"
```

## Step 4: Run Driller

```bash
# Make the finder script executable
chmod +x macos_vulnerability_finder.py

# Run analysis
python3 macos_vulnerability_finder.py ./vulnerable_test \
    --seed-dir ./seeds \
    --output ./results \
    --verbose
```

**Expected output:**
- Driller will generate new inputs attempting to reach different code paths
- It should find inputs that trigger the "secret found" path
- It may discover the crash condition

## Step 5: Analyze Results

```bash
# List generated inputs
ls -lh results/

# Test a generated input manually
./vulnerable_test results/driller_seed1_0000

# Check for crashes in system logs
ls -lt ~/Library/Logs/DiagnosticReports/ | head -5
```

## Example Output

```
2024-01-09 12:34:56 [INFO] Starting Driller analysis on: ./vulnerable_test
2024-01-09 12:34:56 [INFO] Found 3 seed files
2024-01-09 12:34:57 [INFO] Processing seed: seed1.txt
2024-01-09 12:35:02 [INFO] Generated 5 new inputs from seed1.txt
2024-01-09 12:35:02 [INFO] Processing seed: seed2.txt
2024-01-09 12:35:08 [INFO] Generated 3 new inputs from seed2.txt
2024-01-09 12:35:08 [INFO] Processing seed: seed3.txt
2024-01-09 12:35:15 [INFO] Generated 7 new inputs from seed3.txt
============================================================
ANALYSIS COMPLETE
============================================================
Total new inputs generated: 15
Potential crashes detected: 2
```

## Next Steps

### Test Real Software

```bash
# Example: Test a command-line utility
python3 macos_vulnerability_finder.py /usr/bin/unzip \
    --seed-dir ./zip_seeds \
    --output ./unzip_results
```

### Use AFL++ Integration

```bash
# For longer, deeper fuzzing campaigns
python3 macos_vulnerability_finder.py /path/to/binary \
    --mode afl-driller \
    --seed-dir ./seeds \
    --output ./afl_results
```

### Read Full Documentation

```bash
# Comprehensive guide
cat MACOS_SECURITY_RESEARCH.md

# Or open in your browser
open MACOS_SECURITY_RESEARCH.md
```

## Troubleshooting

### "Command not found: driller"
```bash
# Activate the virtual environment
source ~/.driller-venv/bin/activate
```

### "ImportError: No module named angr"
```bash
# Reinstall dependencies
pip install -r requirements.txt
```

### "Cannot execute binary"
```bash
# Add execute permission
chmod +x /path/to/binary
```

### Still Having Issues?

Check the full documentation: `MACOS_SECURITY_RESEARCH.md`

## Resources

- **Project Repository**: https://github.com/shellphish/driller
- **angr Documentation**: https://docs.angr.io/
- **AFL++ Guide**: https://aflplus.plus/
- **Report to Apple**: https://support.apple.com/en-us/HT201220

---

**Happy (responsible) vulnerability hunting! 🔍🛡️**
