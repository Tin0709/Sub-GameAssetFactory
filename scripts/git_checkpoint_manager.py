#!/usr/bin/env python3
"""Open the desktop app, restoring saved checkpoint and guarded push preferences."""
import argparse
from checkpoint_manager.desktop import main

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--auto-commit', action='store_true',
                        help='Enable local checkpoints after the initial scan; saved push settings apply.')
    parser.add_argument('--auto-repo', action='append', default=[], metavar='NAME',
                        help='Enable only this named repository after scanning (repeatable); saved push settings apply.')
    parser.add_argument('--native-ui', action='store_true', help='Open the classic Tk interface.')
    args = parser.parse_args()
    main(auto_commit=args.auto_commit, auto_repos=args.auto_repo, native_ui=args.native_ui)
