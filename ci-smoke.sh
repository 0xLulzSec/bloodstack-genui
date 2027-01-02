#!/usr/bin/env bash
# CI smoke for bloodstack-genui: README example output verbatim, and
# a clean consumer package running the README quick-start snippet
# verbatim through a path dependency. No CLI ships in examples/
# (it is a runnable example program, not a CLI), so there are no
# CLI exit codes to pin beyond the example's own exit 0.
set -u
export PATH="$HOME/.blood/bin:$PATH"
BLOOD_BIN="${BLOOD_BIN:-blood}"
cd "$(dirname "$0")" || exit 1
TMP="$(mktemp -d /tmp/bloodstack-genui-smoke.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
fails=0
expect_rc() { # wanted label command...
  local want="$1" label="$2"; shift 2
  "$@" > "$TMP/out.txt" 2> "$TMP/err.txt"
  local rc=$?
  if [ "$rc" -ne "$want" ]; then
    echo "SMOKE FAIL: $label: exit $rc, want $want"
    cat "$TMP/out.txt" "$TMP/err.txt"
    fails=$((fails+1))
  else
    echo "ok: $label (exit $rc)"
  fi
}

# README example, verbatim output (README "Example" section,
# examples/README.md: cd examples && blood run).
run_example() { (cd examples && timeout 300 "$BLOOD_BIN" run); }
expect_rc 0 "example blood run" run_example
cat > "$TMP/expected-example.txt" <<'EOF'
<div class="genui genui-stack genui-gap-md"><h1 class="genui genui-heading">Weekly report</h1><p class="genui genui-text">Revenue grew &lt;strong&gt;12%&lt;/strong&gt; &amp; costs fell.</p><article class="genui genui-card genui-tone-success"><h3 class="genui-card-title">Highlights</h3><ul class="genui genui-list"><li class="genui genui-list_item">1,240 new signups</li><li class="genui genui-list_item">Churn down to 1.8%</li></ul></article><label class="genui genui-progress">Goal<progress value="72" max="100"></progress></label><div class="genui genui-row genui-gap-sm"><button type="button" class="genui genui-button genui-variant-primary" data-action="report.export">Export</button><a class="genui genui-link" href="https://example.com/report" target="_blank" rel="noopener noreferrer">Details</a></div></div>
<div class="genui genui-stack"><h2 class="genui genui-heading">Built in Blood</h2><p class="genui genui-text">Builders and JSON produce the same validated tree.</p><button type="button" class="genui genui-button genui-variant-primary" data-action="save">Save</button></div>
rejected: root: 'href' is not an allowed URL
EOF
diff -u "$TMP/expected-example.txt" "$TMP/out.txt" \
  || { echo "SMOKE FAIL: example output drifted from README"; fails=$((fails+1)); }

# Clean consumer: fresh package, path dependency on this library,
# README quick-start snippet verbatim as its main.
mkdir -p "$TMP/ws/consumer"
cp -r "$PWD" "$TMP/ws/bloodstack-genui"
cat > "$TMP/ws/workspace.blood" <<'EOF'
Workspace {
    members: ["consumer", "bloodstack-genui"]
    toolchain: "0.0.30"
}
EOF
cat > "$TMP/ws/consumer/package.blood" <<'EOF'
Package {
    name: "genui_consumer"
    version: "0.1.0"
    entry: "app.main"
    caps: [.Stdio]
    deps: [
        Dep { name: "bloodstack_genui", source: .Path { path: "../bloodstack-genui" }, caps: [] }
    ]
}
EOF
cat > "$TMP/ws/consumer/main.blood" <<'EOF'
namespace app

pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    let spec = "{\"component\":\"stack\",\"props\":{\"gap\":\"md\"},\"children\":[{\"component\":\"heading\",\"props\":{\"level\":1,\"text\":\"Weekly report\"}},{\"component\":\"text\",\"text\":\"Revenue grew <strong>12%</strong>.\"},{\"component\":\"button\",\"props\":{\"label\":\"Export\",\"action\":\"report.export\"}}]}"
    match bloodstack_genui.render_json(spec) {
        .Ok(html) => std.sys.Stdio.write_out("${html}\n")?,
        .Err(errors) => {
            for e in errors { std.sys.Stdio.write_out("error: ${e}\n")? }
        },
    }
}
EOF
run_consumer() { (cd "$TMP/ws/consumer" && timeout 300 "$BLOOD_BIN" run); }
expect_rc 0 "clean consumer blood run" run_consumer
cat > "$TMP/expected-consumer.txt" <<'EOF'
<div class="genui genui-stack genui-gap-md"><h1 class="genui genui-heading">Weekly report</h1><p class="genui genui-text">Revenue grew &lt;strong&gt;12%&lt;/strong&gt;.</p><button type="button" class="genui genui-button genui-variant-primary" data-action="report.export">Export</button></div>
EOF
diff -u "$TMP/expected-consumer.txt" "$TMP/out.txt" \
  || { echo "SMOKE FAIL: consumer quick-start output drifted from README"; fails=$((fails+1)); }

echo "genui smoke: $fails failure(s)"
[ "$fails" -eq 0 ]
