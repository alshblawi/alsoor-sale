# Adds the public Supabase client values from config/supabase.json to
# DART_DEFINES for this Xcode build. Release installs otherwise compile
# without a key, and sign-in stays disabled. The file is gitignored.
# Secret keys are refused and are never printed.

if [ -z "${SRCROOT:-}" ]; then
  return 0 2>/dev/null || exit 0
fi

_supabase_config="$SRCROOT/../config/supabase.json"
if [ ! -f "$_supabase_config" ]; then
  return 0 2>/dev/null || exit 0
fi

_supabase_defines_file="$(mktemp)"
python3 - "$_supabase_config" "$_supabase_defines_file" <<'PY'
import base64
import json
import sys

config_path, output_path = sys.argv[1], sys.argv[2]
existing = __import__("os").environ.get("DART_DEFINES", "")

def names(value):
    found = set()
    for part in value.split(","):
        if not part:
            continue
        try:
            decoded = base64.b64decode(part).decode()
        except Exception:
            continue
        found.add(decoded.split("=", 1)[0])
    return found

def encode(pair):
    return base64.b64encode(pair.encode()).decode()

def role(token):
    parts = token.split(".")
    if len(parts) != 3:
        return None
    payload = parts[1]
    payload += "=" * ((4 - len(payload) % 4) % 4)
    try:
        claims = json.loads(base64.urlsafe_b64decode(payload))
    except Exception:
        return None
    value = claims.get("role") if isinstance(claims, dict) else None
    return value if isinstance(value, str) else None

with open(config_path, encoding="utf-8") as handle:
    data = json.load(handle)

url = str(data.get("SUPABASE_URL") or "").strip()
anon = str(data.get("SUPABASE_ANON_KEY") or "").strip()
publishable = str(data.get("SUPABASE_PUBLISHABLE_KEY") or "").strip()
key = anon or publishable
if key.startswith("sb_secret_") or role(key) == "service_role":
    sys.stderr.write(
        "error: config/supabase.json contains a secret key. "
        "Use the anon or publishable key.\n"
    )
    sys.exit(1)

present = names(existing)
extras = []
if url and "SUPABASE_URL" not in present:
    extras.append(encode(f"SUPABASE_URL={url}"))
if anon and "SUPABASE_ANON_KEY" not in present:
    extras.append(encode(f"SUPABASE_ANON_KEY={anon}"))
elif publishable and "SUPABASE_PUBLISHABLE_KEY" not in present and "SUPABASE_ANON_KEY" not in present:
    extras.append(encode(f"SUPABASE_PUBLISHABLE_KEY={publishable}"))

parts = [part for part in [existing, *extras] if part]
with open(output_path, "w", encoding="utf-8") as handle:
    if extras:
        handle.write(",".join(parts))
PY
_supabase_status=$?
if [ "$_supabase_status" -ne 0 ]; then
  rm -f "$_supabase_defines_file"
  exit "$_supabase_status"
fi

if [ -s "$_supabase_defines_file" ]; then
  DART_DEFINES="$(cat "$_supabase_defines_file")"
  export DART_DEFINES
fi
rm -f "$_supabase_defines_file"
unset _supabase_config _supabase_defines_file _supabase_status
