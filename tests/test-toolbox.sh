#!/bin/bash
set -eu

root=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"

cat > "$tmp/bin/docker" <<'EOF'
#!/bin/bash
case "$1" in
  image)
    if [ "${3:-}" = --format ]; then
      case "$4" in
        *Entrypoint*) echo null ;;
        *) echo true ;;
      esac
    fi
    ;;
  run)
    cat >/dev/null
    case "$CHECK_MODE" in
      success) echo 'PASS command capsh' ;;
      fail) echo 'FAIL command capsh is missing' ;;
      interrupted) echo 'PASS command capsh'; exit 13 ;;
    esac
    ;;
  images) echo 'cgal/testsuite-docker:test-toolbox' ;;
esac
EOF
chmod +x "$tmp/bin/docker"
export PATH="$tmp/bin:$PATH" CONTAINER_ENGINE=docker

CHECK_MODE=success bash "$root/check-toolbox.sh" test-image > "$tmp/output"
if CHECK_MODE=fail bash "$root/check-toolbox.sh" test-image > "$tmp/output"; then
  echo "Expected a failed toolbox check" >&2
  exit 1
fi
grep -q 'FAIL command capsh is missing' "$tmp/output"
if CHECK_MODE=interrupted bash "$root/check-toolbox.sh" test-image > "$tmp/output"; then
  echo "Expected an interrupted toolbox probe to fail" >&2
  exit 1
fi
grep -q 'FAIL could not run the checks (exit status 13)' "$tmp/output"

awk '
  /^    - name: Check the Toolbx images$/ { found=1; next }
  found && /^    - name:/ { exit }
  found && /^        / { sub(/^        /, ""); print }
' "$root/.github/workflows/tests.yml" > "$tmp/workflow-check.sh"

cat > "$tmp/check-toolbox.sh" <<'EOF'
#!/bin/bash
case "$CHECK_MODE" in
  success) echo 'PASS command capsh' ;;
  fail) echo 'FAIL command capsh is missing'; exit 1 ;;
  interrupted) echo 'checker crashed' >&2; exit 2 ;;
esac
EOF
chmod +x "$tmp/check-toolbox.sh"
cd "$tmp"
export ACTIONS_RUNNER_DEBUG='' GITHUB_STEP_SUMMARY="$tmp/summary"
CHECK_MODE=success bash "$tmp/workflow-check.sh"
for mode in fail interrupted; do
  : > "$GITHUB_STEP_SUMMARY"
  if CHECK_MODE="$mode" bash "$tmp/workflow-check.sh" 2> "$tmp/error"; then
    echo "Expected workflow toolbox check to fail for $mode" >&2
    exit 1
  fi
  grep -q 'Failures: 1' "$GITHUB_STEP_SUMMARY"
done
grep -q 'checker crashed' "$tmp/error"

echo "toolbox tests passed"
