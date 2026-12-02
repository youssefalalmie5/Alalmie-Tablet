#!/usr/bin/env python3
"""
Mock external process for testing Invoke-ExternalProcess / Invoke-ExternalTool.
Simulates various scenarios: success, failure, timeout, large output, cancellation.

Usage:
  python mock_process.py --mode <mode> [--delay <seconds>] [--output-size <bytes>]

Modes:
  success       - Exit 0 after delay (default 2s)
  fail          - Exit 1 after delay
  timeout       - Sleep forever (must be killed by timeout or STOP)
  large-stdout  - Write --output-size bytes to stdout then exit 0
  large-stderr  - Write --output-size bytes to stderr then exit 0
  large-both    - Write --output-size bytes to both stdout and stderr
  crash         - Exit 99 immediately (simulates engine crash)
  slow-output   - Write 1 line per second for --delay seconds (simulates streaming)
"""
import argparse
import sys
import time


def main():
    parser = argparse.ArgumentParser(description='Mock process for testing')
    parser.add_argument('--mode', required=True,
                        choices=['success', 'fail', 'timeout', 'large-stdout',
                                 'large-stderr', 'large-both', 'crash', 'slow-output'])
    parser.add_argument('--delay', type=float, default=2.0,
                        help='Seconds to wait before exiting (default 2)')
    parser.add_argument('--output-size', type=int, default=1048576,
                        help='Bytes of output for large-* modes (default 1MB)')
    args = parser.parse_args()

    if args.mode == 'success':
        time.sleep(args.delay)
        print('Operation completed successfully.')
        sys.exit(0)

    elif args.mode == 'fail':
        time.sleep(args.delay)
        print('Error: simulated failure', file=sys.stderr)
        sys.exit(1)

    elif args.mode == 'timeout':
        # Sleep indefinitely — must be killed externally
        print('Starting long operation...')
        while True:
            time.sleep(1)

    elif args.mode == 'large-stdout':
        # Write large output to stdout
        chunk = 'X' * 1000 + '\n'  # 1001 bytes per line
        written = 0
        while written < args.output_size:
            sys.stdout.write(chunk)
            written += len(chunk)
        sys.stdout.flush()
        sys.exit(0)

    elif args.mode == 'large-stderr':
        chunk = 'E' * 1000 + '\n'
        written = 0
        while written < args.output_size:
            sys.stderr.write(chunk)
            written += len(chunk)
        sys.stderr.flush()
        sys.exit(0)

    elif args.mode == 'large-both':
        chunk_out = 'O' * 500 + '\n'
        chunk_err = 'E' * 500 + '\n'
        written = 0
        while written < args.output_size:
            sys.stdout.write(chunk_out)
            sys.stderr.write(chunk_err)
            written += len(chunk_out)
        sys.stdout.flush()
        sys.stderr.flush()
        sys.exit(0)

    elif args.mode == 'crash':
        sys.exit(99)

    elif args.mode == 'slow-output':
        for i in range(int(args.delay)):
            print(f'Progress: step {i+1}/{int(args.delay)}')
            sys.stdout.flush()
            time.sleep(1)
        print('Done.')
        sys.exit(0)


if __name__ == '__main__':
    main()
