#!/usr/bin/env python3
"""
Upload strace dataset to Hugging Face Hub.
"""

import os
from pathlib import Path
from huggingface_hub import HfApi, login, create_repo

def upload_dataset(repo_id, dataset_dir="./hf_dataset", private=True):
    """
    Upload dataset to Hugging Face Hub.

    Args:
        repo_id: Repository ID (e.g., "username/strace-dataset")
        dataset_dir: Directory containing the formatted dataset
        private: Whether the dataset should be private
    """

    print(f"📤 Uploading dataset to {repo_id}")
    print(f"   Source: {dataset_dir}")
    print(f"   Private: {private}")
    print()

    # Check if dataset directory exists
    if not Path(dataset_dir).exists():
        print(f"❌ Error: Dataset directory '{dataset_dir}' not found")
        print("   Run format_for_hf.py first to create the dataset")
        return

    # Initialize API
    api = HfApi()

    # Check if logged in
    try:
        user = api.whoami()
        print(f"✓ Logged in as: {user['name']}")
    except Exception as e:
        print("❌ Not logged in to Hugging Face")
        print("   Run: huggingface-cli login")
        return

    # Create repository if it doesn't exist
    try:
        print(f"\nCreating repository {repo_id}...")
        create_repo(
            repo_id=repo_id,
            repo_type="dataset",
            private=private,
            exist_ok=True
        )
        print(f"✓ Repository ready")
    except Exception as e:
        print(f"⚠ Repository may already exist: {e}")

    # Upload all files from the dataset directory
    print(f"\nUploading files from {dataset_dir}...")
    try:
        api.upload_folder(
            folder_path=dataset_dir,
            repo_id=repo_id,
            repo_type="dataset",
        )
        print(f"\n✅ Upload complete!")
        print(f"\n🔗 View your dataset at: https://huggingface.co/datasets/{repo_id}")

    except Exception as e:
        print(f"\n❌ Upload failed: {e}")
        raise

if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="Upload strace dataset to Hugging Face Hub")
    parser.add_argument("repo_id",
                       help="Repository ID (e.g., 'username/strace-dataset')")
    parser.add_argument("--dataset-dir", default="./hf_dataset",
                       help="Dataset directory (default: ./hf_dataset)")
    parser.add_argument("--public", action="store_true",
                       help="Make dataset public (default: private)")

    args = parser.parse_args()

    upload_dataset(
        repo_id=args.repo_id,
        dataset_dir=args.dataset_dir,
        private=not args.public
    )
