#!/usr/bin/env bash
# PostToolUse: format the Dart file Claude just edited. Never blocks the edit.
f=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null)
case "$f" in
  *.g.dart) ;;
  *.dart) command -v dart >/dev/null 2>&1 && dart format "$f" >/dev/null 2>&1 ;;
esac
exit 0
