#!/usr/bin/env python3
"""
Format strace dataset for Hugging Face upload.
Converts strace traces and metadata into Parquet format with text content.
"""

import json
import os
from pathlib import Path
from datasets import Dataset
import pyarrow as pa
import pyarrow.parquet as pq

def load_strace_dataset(data_dir="./data"):
    """Load all strace traces and metadata into a structured dataset."""

    # Load metadata
    metadata_file = Path(data_dir) / "metadata.json"
    with open(metadata_file) as f:
        metadata = json.load(f)

    # Build dataset rows
    rows = []
    for entry in metadata:
        trace_path = Path(data_dir) / entry["trace_file"]

        # Read the strace content
        with open(trace_path) as f:
            strace_content = f.read()

        row = {
            "id": entry["name"],
            "category": entry["category"],
            "command": entry["command"],
            "strace": strace_content,
            "duration": entry["duration"],
            "timestamp": entry["timestamp"],
            "num_lines": strace_content.count('\n'),
            "size_bytes": len(strace_content.encode('utf-8'))
        }
        rows.append(row)

    return rows

def create_parquet_dataset(output_dir="./hf_dataset"):
    """Create Parquet files for Hugging Face upload."""

    print("Loading strace dataset...")
    rows = load_strace_dataset()

    print(f"Loaded {len(rows)} traces")

    # Create Hugging Face dataset
    dataset = Dataset.from_list(rows)

    # Create output directory
    os.makedirs(output_dir, exist_ok=True)

    # Save as Parquet (HF native format)
    output_file = Path(output_dir) / "train.parquet"
    dataset.to_parquet(output_file)

    print(f"\n✅ Dataset saved to {output_file}")
    print(f"\nDataset info:")
    print(f"  Total traces: {len(rows)}")
    print(f"  Categories: {len(set(r['category'] for r in rows))}")
    print(f"  Total size: {sum(r['size_bytes'] for r in rows) / 1024 / 1024:.2f} MB")
    print(f"\nColumn schema:")
    for col_name, col_type in dataset.features.items():
        print(f"  - {col_name}: {col_type}")

    # Print sample
    print(f"\nSample entry:")
    sample = rows[0]
    for key in ["id", "category", "command", "duration", "num_lines", "size_bytes"]:
        print(f"  {key}: {sample[key]}")
    print(f"  strace (first 200 chars): {sample['strace'][:200]}...")

    return dataset

def create_jsonl_dataset(output_dir="./hf_dataset"):
    """Alternative: Create JSONL format (also supported by HF)."""

    print("Loading strace dataset...")
    rows = load_strace_dataset()

    os.makedirs(output_dir, exist_ok=True)
    output_file = Path(output_dir) / "train.jsonl"

    with open(output_file, 'w') as f:
        for row in rows:
            f.write(json.dumps(row) + '\n')

    print(f"✅ JSONL dataset saved to {output_file}")
    return rows

if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="Format strace dataset for Hugging Face")
    parser.add_argument("--format", choices=["parquet", "jsonl", "both"], default="parquet",
                       help="Output format (default: parquet)")
    parser.add_argument("--output", default="./hf_dataset",
                       help="Output directory (default: ./hf_dataset)")

    args = parser.parse_args()

    if args.format in ["parquet", "both"]:
        create_parquet_dataset(args.output)

    if args.format in ["jsonl", "both"]:
        print("\nCreating JSONL format...")
        create_jsonl_dataset(args.output)

    print(f"\n📦 Dataset ready for upload from: {args.output}")
    print("\nNext steps:")
    print("  1. huggingface-cli login")
    print("  2. Run the upload script: python3 upload_to_hf.py")
