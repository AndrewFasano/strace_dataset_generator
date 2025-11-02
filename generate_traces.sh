#!/bin/bash

# Strace Training Data Generator
# Generates comprehensive strace traces from common Linux utilities
# Safe for open-source release - no sensitive data or destructive operations

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="$SCRIPT_DIR/data"
TEMP_DIR=$(mktemp -d)
METADATA_FILE="$OUTPUT_DIR/metadata.json"
REPETITIONS=3  # Number of times to run each command

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "🔬 Strace Training Data Generator"
echo "=================================="
echo "Output directory: $OUTPUT_DIR"
echo "Temporary workspace: $TEMP_DIR"
echo ""

# Create output directory structure
mkdir -p "$OUTPUT_DIR"/{file_io,text_processing,process_system,networking,compression,scripting,permissions,data_operations}

# Initialize metadata
echo "[]" > "$METADATA_FILE"

# Function to run a command with strace and save output
run_trace() {
    local category=$1
    local name=$2
    shift 2
    local cmd="$@"

    # Run the command multiple times
    for i in $(seq 1 $REPETITIONS); do
        local suffix=""
        if [ $REPETITIONS -gt 1 ]; then
            suffix="_run${i}"
        fi

        local trace_file="$OUTPUT_DIR/$category/${name}${suffix}.strace"
        local start_time=$(date +%s.%N)

        echo -e "${BLUE}[RUN $i/$REPETITIONS]${NC} $category/$name: $cmd"

        # Run with strace, capture both stdout/stderr
        strace -f -s 256 -tt -T -o "$trace_file" $cmd > /dev/null 2>&1 || true

        local end_time=$(date +%s.%N)
        local duration=$(awk "BEGIN {print $end_time - $start_time}")

        # Add metadata entry
        local temp_metadata=$(mktemp)
        jq --arg cat "$category" \
           --arg nm "${name}${suffix}" \
           --arg cmd "$cmd" \
           --argjson dur "$duration" \
           --arg tf "$category/${name}${suffix}.strace" \
           --arg ts "$(date -Iseconds)" \
           --argjson run "$i" \
           '. += [{"category": $cat, "name": $nm, "command": $cmd, "duration": $dur, "trace_file": $tf, "timestamp": $ts, "run_number": $run}]' \
           "$METADATA_FILE" > "$temp_metadata"
        mv "$temp_metadata" "$METADATA_FILE"

        echo -e "${GREEN}[OK]${NC} Saved to $trace_file (${duration}s)"
    done
}

# Prepare test data in temporary directory
cd "$TEMP_DIR"
echo "Setting up test data in $TEMP_DIR..."

# Create test files
echo "Hello, World!" > test.txt
echo -e "Line 1\nLine 2\nLine 3\nLine 4\nLine 5" > lines.txt
echo -e "apple\nbanana\napple\ncherry\napple" > fruits.txt
seq 1 100 > numbers.txt
dd if=/dev/urandom of=binary.dat bs=1024 count=10 2>/dev/null
echo -e "Name,Age\nAlice,30\nBob,25\nCharlie,35" > data.csv
mkdir -p testdir/subdir
echo "nested file" > testdir/subdir/nested.txt
cp test.txt testdir/

# Create a simple script
cat > script.sh << 'EOF'
#!/bin/bash
echo "Hello from script"
sleep 0.1
EOF
chmod +x script.sh

cat > test.py << 'EOF'
#!/usr/bin/env python3
print("Hello from Python")
import os
os.getpid()
EOF

echo ""
echo "Generating traces..."
echo ""

# ===== FILE I/O OPERATIONS =====
echo "📁 File I/O Operations"

run_trace "file_io" "cat_simple" cat test.txt
run_trace "file_io" "cat_multiple" cat test.txt lines.txt
run_trace "file_io" "head_default" head lines.txt
run_trace "file_io" "head_n3" head -n 3 lines.txt
run_trace "file_io" "tail_default" tail lines.txt
run_trace "file_io" "tail_n2" tail -n 2 lines.txt
run_trace "file_io" "less_quit" bash -c "echo q | less test.txt"
run_trace "file_io" "cp_file" cp test.txt test_copy.txt
run_trace "file_io" "cp_recursive" cp -r testdir testdir_copy
run_trace "file_io" "mv_file" mv test_copy.txt test_renamed.txt
run_trace "file_io" "touch_create" touch newfile.txt
run_trace "file_io" "touch_update" touch test.txt
run_trace "file_io" "mkdir_simple" mkdir newdir
run_trace "file_io" "mkdir_parents" mkdir -p deep/nested/dir
run_trace "file_io" "rmdir_empty" rmdir newdir
run_trace "file_io" "rm_file" rm newfile.txt
run_trace "file_io" "rm_recursive" rm -rf testdir_copy
run_trace "file_io" "find_name" find . -name "*.txt"
run_trace "file_io" "find_type" find . -type f
run_trace "file_io" "stat_file" stat test.txt
run_trace "file_io" "file_type" file test.txt binary.dat
run_trace "file_io" "ls_simple" ls
run_trace "file_io" "ls_long" ls -la
run_trace "file_io" "du_size" du -sh .
run_trace "file_io" "df_info" df -h .

# ===== TEXT PROCESSING =====
echo ""
echo "📝 Text Processing"

run_trace "text_processing" "grep_simple" grep "Line" lines.txt
run_trace "text_processing" "grep_ignorecase" grep -i "HELLO" test.txt
run_trace "text_processing" "grep_recursive" grep -r "Hello" .
run_trace "text_processing" "grep_count" grep -c "apple" fruits.txt
run_trace "text_processing" "sed_substitute" sed 's/apple/orange/' fruits.txt
run_trace "text_processing" "sed_delete" sed '/Line 2/d' lines.txt
run_trace "text_processing" "awk_print" awk '{print \$1}' data.csv
run_trace "text_processing" "awk_filter" awk -F, '\$2 > 27' data.csv
run_trace "text_processing" "sort_default" sort fruits.txt
run_trace "text_processing" "sort_numeric" sort -n numbers.txt
run_trace "text_processing" "sort_reverse" sort -r fruits.txt
run_trace "text_processing" "uniq_default" uniq fruits.txt
run_trace "text_processing" "uniq_count" uniq -c fruits.txt
run_trace "text_processing" "cut_fields" cut -d, -f1 data.csv
run_trace "text_processing" "cut_chars" cut -c1-5 test.txt
run_trace "text_processing" "paste_files" paste test.txt lines.txt
run_trace "text_processing" "wc_lines" wc -l lines.txt
run_trace "text_processing" "wc_words" wc -w test.txt
run_trace "text_processing" "wc_chars" wc -c test.txt
run_trace "text_processing" "tr_upper" tr 'a-z' 'A-Z' < test.txt
run_trace "text_processing" "tr_delete" tr -d 'aeiou' < test.txt
run_trace "text_processing" "diff_files" diff test.txt lines.txt
run_trace "text_processing" "cmp_files" cmp test.txt lines.txt

# ===== PROCESS & SYSTEM INFO =====
echo ""
echo "⚙️  Process & System Info"

run_trace "process_system" "ps_default" ps
run_trace "process_system" "ps_aux" ps aux
run_trace "process_system" "ps_forest" ps -ef --forest
run_trace "process_system" "pgrep_bash" pgrep bash
run_trace "process_system" "top_batch" top -b -n 1
run_trace "process_system" "uptime" uptime
run_trace "process_system" "who" who
run_trace "process_system" "whoami" whoami
run_trace "process_system" "id" id
run_trace "process_system" "uname_all" uname -a
run_trace "process_system" "hostname" hostname
run_trace "process_system" "env" env
run_trace "process_system" "printenv" printenv
run_trace "process_system" "date" date
run_trace "process_system" "cal" cal
run_trace "process_system" "free" free -h
run_trace "process_system" "vmstat" vmstat

# ===== NETWORKING =====
echo ""
echo "🌐 Networking"

run_trace "networking" "ping_local" timeout 2 ping -c 3 127.0.0.1
run_trace "networking" "curl_httpbin" timeout 5 curl -s http://httpbin.org/get
run_trace "networking" "curl_headers" timeout 5 curl -I http://example.com
run_trace "networking" "wget_spider" timeout 5 wget --spider http://example.com
run_trace "networking" "host_dns" host example.com
run_trace "networking" "dig_query" dig example.com +short
run_trace "networking" "nslookup" nslookup example.com
run_trace "networking" "ip_addr" ip addr show
run_trace "networking" "ip_route" ip route show
run_trace "networking" "ss_listening" ss -tuln
run_trace "networking" "netstat" netstat -tuln

# ===== COMPRESSION & ARCHIVES =====
echo ""
echo "📦 Compression & Archives"

run_trace "compression" "tar_create" tar -cf archive.tar test.txt lines.txt
run_trace "compression" "tar_extract" tar -xf archive.tar -C deep/nested/dir/
run_trace "compression" "tar_list" tar -tf archive.tar
run_trace "compression" "tar_gzip_create" tar -czf archive.tar.gz test.txt lines.txt
run_trace "compression" "tar_gzip_extract" tar -xzf archive.tar.gz -C deep/
run_trace "compression" "gzip_compress" gzip -c test.txt > test.txt.gz
run_trace "compression" "gzip_decompress" gunzip -c test.txt.gz > test_unzipped.txt
run_trace "compression" "bzip2_compress" bzip2 -c lines.txt > lines.txt.bz2
run_trace "compression" "bzip2_decompress" bunzip2 -c lines.txt.bz2 > lines_unzipped.txt
run_trace "compression" "zip_create" zip archive.zip fruits.txt numbers.txt
run_trace "compression" "zip_list" unzip -l archive.zip
run_trace "compression" "unzip_extract" unzip -q archive.zip -d deep/nested/

# ===== SCRIPTING & EXECUTION =====
echo ""
echo "💻 Scripting & Execution"

run_trace "scripting" "bash_script" bash script.sh
run_trace "scripting" "sh_script" sh script.sh
run_trace "scripting" "bash_command" bash -c "echo hello && pwd"
run_trace "scripting" "python_script" python3 test.py
run_trace "scripting" "python_command" python3 -c "print('inline python')"
run_trace "scripting" "sleep" sleep 0.5
run_trace "scripting" "echo" echo "Hello, World!"
run_trace "scripting" "printf" printf "Formatted: %s\n" "text"
run_trace "scripting" "yes_limited" timeout 1 yes > /dev/null
run_trace "scripting" "seq_range" seq 1 10
run_trace "scripting" "seq_step" seq 0 5 50
run_trace "scripting" "true_cmd" true
run_trace "scripting" "false_cmd" false
run_trace "scripting" "test_expr" test -f test.txt
run_trace "scripting" "expr_calc" expr 5 + 3

# ===== PERMISSIONS & OWNERSHIP =====
echo ""
echo "🔐 Permissions & Ownership"

run_trace "permissions" "chmod_numeric" chmod 644 test_renamed.txt
run_trace "permissions" "chmod_symbolic" chmod u+x test_renamed.txt
run_trace "permissions" "chmod_recursive" chmod -R 755 deep/
run_trace "permissions" "ls_permissions" ls -l test.txt
run_trace "permissions" "umask_show" umask
run_trace "permissions" "umask_set" umask 022

# ===== DATA OPERATIONS =====
echo ""
echo "🔢 Data Operations"

run_trace "data_operations" "dd_urandom" dd if=/dev/urandom of=random.dat bs=1024 count=5
run_trace "data_operations" "dd_zero" dd if=/dev/zero of=zero.dat bs=1024 count=5
run_trace "data_operations" "base64_encode" base64 test.txt
run_trace "data_operations" "base64_decode" base64 -d < test.txt
run_trace "data_operations" "md5sum" md5sum test.txt
run_trace "data_operations" "sha1sum" sha1sum test.txt
run_trace "data_operations" "sha256sum" sha256sum test.txt
run_trace "data_operations" "hexdump" hexdump -C -n 64 binary.dat
run_trace "data_operations" "od_octal" od -c test.txt
run_trace "data_operations" "strings" strings binary.dat

echo ""
echo "=================================="
echo "✅ Trace generation complete!"
echo ""
echo "Summary:"
echo "  Output directory: $OUTPUT_DIR"
echo "  Total traces: $(jq 'length' $METADATA_FILE)"
echo "  Metadata file: $METADATA_FILE"
echo ""

# Cleanup
cd /
rm -rf "$TEMP_DIR"
echo "🧹 Cleaned up temporary directory"
echo ""
echo "Dataset is ready for open source release!"
