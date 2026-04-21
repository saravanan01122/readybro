#!/usr/bin/env python3
"""
Remove print() and debugPrint() statements from Dart files in ReadyBro monorepo.

This script walks through all .dart files in rbnet/lib, engineerbro/lib, and adminbro/lib
directories and removes standalone print and debugPrint statements.

Handles:
- Single-line print statements: print('hello');
- Multi-line print statements spanning multiple lines
- Proper indentation preservation
- Reports removal counts per app
"""

import os
import re
import sys
from typing import List, Tuple

def remove_print_statements(file_path: str) -> int:
    """
    Remove print and debugPrint statements from a Dart file.
    
    Args:
        file_path: Path to the .dart file
        
    Returns:
        Number of statements removed
    """
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()
    except Exception as e:
        print(f"Error reading {file_path}: {e}")
        return 0
    
    original_content = content
    removed_count = 0
    
    # Pattern to match print/debugPrint statements
    # This regex captures complete statements including multi-line ones
    patterns = [
        # Single line: print('something'); or debugPrint('something');
        r'^\s*(print|debugPrint)\s*\([^;]*\);\s*$',
        # Multi-line: print( ... spanning multiple lines ... );
        r'^\s*(print|debugPrint)\s*\([^;]*?\);?\s*$'
    ]
    
    lines = content.splitlines(keepends=True)
    
    i = 0
    while i < len(lines):
        line = lines[i].rstrip()
        
        # Check for start of print/debugPrint statement
        print_start_match = re.match(r'^(\s*)(print|debugPrint)\s*\(', line)
        
        if print_start_match:
            start_idx = i
            indent = print_start_match.group(1)
            statement_type = print_start_match.group(2)
            
            # Count parentheses to find end of statement
            paren_count = 0
            statement_lines = []
            found_end = False
            
            j = i
            while j < len(lines):
                current_line = lines[j]
                statement_lines.append(current_line)
                
                # Count parentheses in this line
                for char in current_line:
                    if char == '(':
                        paren_count += 1
                    elif char == ')':
                        paren_count -= 1
                        
                # Check if statement ends with semicolon after balanced parentheses
                if paren_count == 0 and ');' in current_line:
                    found_end = True
                    break
                    
                j += 1
            
            if found_end:
                # Remove the statement lines
                for k in range(len(statement_lines)):
                    lines.pop(start_idx)
                removed_count += 1
                # Don't increment i since we removed lines
                continue
        
        i += 1
    
    # Write back if changes were made  
    if removed_count > 0:
        new_content = ''.join(lines)
        try:
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(new_content)
        except Exception as e:
            print(f"Error writing {file_path}: {e}")
            return 0
            
    return removed_count

def process_app_directory(app_path: str, app_name: str) -> int:
    """
    Process all .dart files in an app's lib directory.
    
    Args:
        app_path: Path to the app directory
        app_name: Display name of the app
        
    Returns:
        Total number of statements removed
    """
    lib_path = os.path.join(app_path, 'lib')
    
    if not os.path.exists(lib_path):
        print(f"Warning: {lib_path} does not exist")
        return 0
    
    total_removed = 0
    file_count = 0
    files_with_removals = []
    
    for root, dirs, files in os.walk(lib_path):
        for file in files:
            if file.endswith('.dart'):
                file_path = os.path.join(root, file)
                removed = remove_print_statements(file_path)
                total_removed += removed
                file_count += 1
                
                if removed > 0:
                    rel_path = os.path.relpath(file_path, app_path)
                    files_with_removals.append((rel_path, removed))
    
    print(f"\n{app_name}:")
    print(f"  Processed {file_count} .dart files")
    print(f"  Total statements removed: {total_removed}")
    
    if files_with_removals:
        print("  Files modified:")
        for file_path, count in files_with_removals:
            print(f"    {file_path}: {count} statement(s)")
    else:
        print("  No print statements found")
    
    return total_removed

def main():
    """Main function to process all three apps."""
    base_path = r"d:\Meena-AI\RBNET\readybro"
    
    if not os.path.exists(base_path):
        print(f"Error: Base path {base_path} does not exist")
        sys.exit(1)
    
    apps = [
        ('rbnet', 'ReadyBro Customer App'),
        ('engineerbro', 'ReadyBro Pro (Engineer App)'),
        ('adminbro', 'Admin Management Panel')
    ]
    
    grand_total = 0
    
    print("Removing print() and debugPrint() statements from Dart files...")
    print("=" * 70)
    
    for app_dir, app_name in apps:
        app_path = os.path.join(base_path, app_dir)
        
        if not os.path.exists(app_path):
            print(f"Warning: App directory {app_path} does not exist")
            continue
            
        removed = process_app_directory(app_path, app_name)
        grand_total += removed
    
    print("\n" + "=" * 70)
    print(f"SUMMARY: {grand_total} print/debugPrint statements removed across all apps")
    
    if grand_total > 0:
        print("\n✓ All print statements have been successfully removed!")
        print("  Remember to test the apps to ensure functionality is not affected.")
    else:
        print("\n✓ No print statements found - apps are already clean!")

if __name__ == "__main__":
    main()