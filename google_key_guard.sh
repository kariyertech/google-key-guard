#!/usr/bin/env bash

set -euo pipefail

APP_BRAND="KARIYER.NET"
APP_NAME="Google Key Guard"
DEFAULT_MODEL="${MODEL:-gemini-2.5-flash}"
KEY_REGEX='AIza[0-9A-Za-z_-]{35}'
APP_WIDTH=70

USE_COLOR=0
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  USE_COLOR=1
fi

paint() {
  local code="$1"
  shift
  if [[ "$USE_COLOR" -eq 1 ]]; then
    printf '\033[%sm%s\033[0m' "$code" "$*"
  else
    printf '%s' "$*"
  fi
}

bold() { paint '1' "$*"; }
dim() { paint '2' "$*"; }
blue() { paint '34' "$*"; }
green() { paint '32' "$*"; }
yellow() { paint '33' "$*"; }
red() { paint '31' "$*"; }
purple() { paint '38;5;93' "$*"; }
cyan() { paint '36' "$*"; }
section_bg() { paint '48;5;24;97;1' "$*"; }

pad_center() {
  local text="$1"
  local width="$2"
  local len="${#text}"
  local left=0
  local right=0
  if (( len < width )); then
    left=$(((width - len) / 2))
    right=$((width - len - left))
  fi
  printf '%*s%s%*s' "$left" '' "$text" "$right" ''
}

repeat_char() {
  local char="$1"
  local count="$2"
  local out=""
  while (( count > 0 )); do
    out+="$char"
    count=$((count - 1))
  done
  printf '%s' "$out"
}

section_badge() {
  local text="$1"
  if [[ "$USE_COLOR" -eq 1 ]]; then
    section_bg "[ $text ]"
  else
    printf '[ %s ]' "$text"
  fi
}

banner() {
  local inner=$((APP_WIDTH - 2))
  local border
  local line1
  local line2
  local line3

  border="+$(repeat_char '-' "$inner")+"
  line1="$(pad_center "${APP_BRAND} SECURITY" "$inner")"
  line2="$(pad_center "${APP_NAME}" "$inner")"
  line3="$(pad_center "Exposure validation and hygiene checks for Google API keys" "$inner")"

  printf '\n'
  printf '%s\n' "$(purple "$border")"
  printf '%s%s%s\n' "$(purple "|")" "$(bold "$line1")" "$(purple "|")"
  printf '%s%s%s\n' "$(purple "|")" "$(bold "$line2")" "$(purple "|")"
  printf '%s%s%s\n' "$(purple "|")" "$(dim "$line3")" "$(purple "|")"
  printf '%s\n' "$(purple "$border")"
  printf '\n\n'
}

command_intro() {
  local title="$1"
  local subtitle="${2:-}"
  printf '%s\n' "$(section_badge "$title")"
  [[ -n "$subtitle" ]] && printf '%s\n' "$(dim "$subtitle")"
  printf '\n'
}

format_cell() {
  local text="$1"
  local width="$2"
  printf "%-${width}s" "$text"
}

upper_text() {
  printf '%s' "$1" | tr '[:lower:]' '[:upper:]'
}

boxed_label() {
  local text="$1"
  printf '[ %s ]' "$(upper_text "$text")"
}

alert_box() {
  local level="$1"
  local message="$2"
  local color_fn="$3"
  local label
  local content
  local width
  local border

  label="$(boxed_label "$level")"
  content="${label} ${message}"
  width="${#content}"
  border="+$(repeat_char '-' "$((width + 2))")+"

  printf '%s\n' "$($color_fn "$border")"
  printf '%s\n' "$($color_fn "| ${content} |")"
  printf '%s\n' "$($color_fn "$border")"
}

style_status_cell() {
  local code="$1"
  local width="$2"
  local cell
  cell="$(format_cell "$(boxed_label "$(short_status "$code")")" "$width")"
  case "$code" in
    ALLOWED)
      red "$cell"
      ;;
    SERVICE_BLOCKED|APP_RESTRICTED|SERVICE_DISABLED)
      green "$cell"
      ;;
    LEAKED_BLOCKED|DENIED_OTHER|HTTP_*)
      yellow "$cell"
      ;;
    *)
      printf '%s' "$cell"
      ;;
  esac
}

style_risk_cell() {
  local risk="$1"
  local width="$2"
  local cell
  cell="$(format_cell "$(boxed_label "$risk")" "$width")"
  case "$risk" in
    critical)
      red "$cell"
      ;;
    high)
      yellow "$cell"
      ;;
    low)
      green "$cell"
      ;;
    *)
      printf '%s' "$cell"
      ;;
  esac
}

usage() {
  cat <<'EOF'
KARIYER.NET Google Key Guard

Usage:
  google_key_guard.sh audit [KEY ...]
  google_key_guard.sh audit -f keys.txt [-v]
  google_key_guard.sh inspect [KEY]
  google_key_guard.sh inspect -n 10 [KEY]
  google_key_guard.sh chat [KEY] [prompt...]
  google_key_guard.sh chat -m gemini-2.5-flash [KEY] [prompt...]
  google_key_guard.sh scan [PATH]
  google_key_guard.sh doctor
  google_key_guard.sh help

Commands:
  audit   Low-impact endpoint checks for models/files/cachedContents
  inspect List files/caches and fetch metadata for the first item in each
  chat    One-shot or interactive Gemini prompt testing
  scan    Regex-based local exposure search for Google API keys
  doctor  Environment checks for bash, curl, jq, and rg
  help    Show this help text

Environment:
  KEY     Default Google API key if not passed as an argument
  MODEL   Default Gemini model for chat mode

Examples:
  ./google_key_guard.sh audit AIza...
  KEY='AIza...' ./google_key_guard.sh audit
  ./google_key_guard.sh audit -f keys.txt -v
  ./google_key_guard.sh inspect AIza...
  KEY='AIza...' ./google_key_guard.sh inspect -n 5
  ./google_key_guard.sh chat AIza... "Merhaba, kendini kisaca tanit."
  KEY='AIza...' ./google_key_guard.sh chat
  ./google_key_guard.sh scan .

Notes:
  - audit mode only performs GET requests to metadata endpoints.
  - inspect mode retrieves list/get metadata for files and cached contents.
  - chat mode requires jq and uses generateContent.
  - scan mode is local-only and never makes network calls.
EOF
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf '%s\n' "$(red "[error]") $1 is required." >&2
    exit 1
  fi
}

has_cmd() {
  command -v "$1" >/dev/null 2>&1
}

make_temp_file() {
  local prefix="$1"
  mktemp "${TMPDIR:-/tmp}/${prefix}.XXXXXX"
}

cleanup_files() {
  local file
  for file in "$@"; do
    [[ -n "${file:-}" ]] && rm -f "$file"
  done
}

mask_key() {
  local key="$1"
  local len="${#key}"
  if (( len <= 12 )); then
    printf '%s' "$key"
    return
  fi
  printf '%s...%s' "${key:0:8}" "${key: -4}"
}

is_google_api_key() {
  local key="${1:-}"
  [[ "$key" == AIza* ]]
}

json_value() {
  local expr="$1"
  local file="$2"
  if has_cmd jq; then
    jq -r "$expr // empty" "$file" 2>/dev/null || true
  fi
}

parse_error_reason() {
  local file="$1"
  if has_cmd jq; then
    jq -r '.error.details[]? | .reason? // empty' "$file" 2>/dev/null | head -n 1 || true
  fi
}

parse_error_message() {
  local file="$1"
  if has_cmd jq; then
    jq -r '.error.message // empty' "$file" 2>/dev/null || true
  fi
}

endpoint_url() {
  local endpoint="$1"
  local key="$2"
  local page_size="${3:-1}"
  case "$endpoint" in
    models)
      printf 'https://generativelanguage.googleapis.com/v1beta/models?key=%s&pageSize=%s' "$key" "$page_size"
      ;;
    files)
      printf 'https://generativelanguage.googleapis.com/v1beta/files?key=%s&pageSize=%s' "$key" "$page_size"
      ;;
    cachedContents)
      printf 'https://generativelanguage.googleapis.com/v1beta/cachedContents?key=%s&pageSize=%s' "$key" "$page_size"
      ;;
    *)
      printf '%s\n' "$(red "[error]") Unknown endpoint: $endpoint" >&2
      exit 1
      ;;
  esac
}

resource_url() {
  local resource_name="$1"
  local key="$2"
  printf 'https://generativelanguage.googleapis.com/v1beta/%s?key=%s' "$resource_name" "$key"
}

http_get() {
  local url="$1"
  local headers_file="$2"
  local body_file="$3"
  curl -sS -D "$headers_file" -o "$body_file" -w '%{http_code}' "$url"
}

classify_response() {
  local endpoint="$1"
  local http_code="$2"
  local body_file="$3"
  local reason
  local message
  local sample

  reason="$(parse_error_reason "$body_file")"
  message="$(parse_error_message "$body_file")"
  sample=""

  if [[ "$http_code" == "200" ]]; then
    case "$endpoint" in
      models)
        sample="$(json_value '.models[0].name' "$body_file")"
        ;;
      files)
        sample="$(json_value '.files[0].name' "$body_file")"
        ;;
      cachedContents)
        sample="$(json_value '.cachedContents[0].name' "$body_file")"
        ;;
    esac
    printf 'ALLOWED|%s' "$sample"
    return
  fi

  case "$reason" in
    API_KEY_SERVICE_BLOCKED)
      printf 'SERVICE_BLOCKED|%s' "$message"
      return
      ;;
    SERVICE_DISABLED)
      printf 'SERVICE_DISABLED|%s' "$message"
      return
      ;;
    API_KEY_HTTP_REFERRER_BLOCKED|API_KEY_IP_ADDRESS_BLOCKED|API_KEY_ANDROID_APP_BLOCKED|API_KEY_IOS_APP_BLOCKED)
      printf 'APP_RESTRICTED|%s' "$message"
      return
      ;;
  esac

  if [[ "$message" == *"reported as leaked"* || "$message" == *"Please use another API key"* ]]; then
    printf 'LEAKED_BLOCKED|%s' "$message"
  elif [[ "$http_code" == "403" ]]; then
    printf 'DENIED_OTHER|%s' "$message"
  else
    printf 'HTTP_%s|%s' "$http_code" "$message"
  fi
}

short_status() {
  case "$1" in
    ALLOWED) printf 'allowed' ;;
    SERVICE_BLOCKED) printf 'blocked' ;;
    APP_RESTRICTED) printf 'restricted' ;;
    SERVICE_DISABLED) printf 'disabled' ;;
    LEAKED_BLOCKED) printf 'leaked' ;;
    DENIED_OTHER) printf 'denied' ;;
    HTTP_*) printf 'error' ;;
    *) printf '%s' "$1" ;;
  esac
}

risk_level() {
  local models="$1"
  local files="$2"
  local cached="$3"

  if [[ "$files" == "ALLOWED" || "$cached" == "ALLOWED" ]]; then
    printf 'critical'
  elif [[ "$models" == "ALLOWED" ]]; then
    printf 'high'
  else
    printf 'low'
  fi
}

print_detail_line() {
  local label="$1"
  local detail="$2"
  [[ -z "$detail" ]] && return
  printf '  %s %s: %s\n' "$(dim "-")" "$label" "$detail"
}

run_audit() {
  require_cmd curl

  local verbose=0
  local keys=()
  local keys_file=""
  local line

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -f|--file)
        [[ $# -lt 2 ]] && { printf '%s\n' "$(red "[error]") Missing value for $1" >&2; exit 1; }
        keys_file="$2"
        shift 2
        ;;
      -v|--verbose)
        verbose=1
        shift
        ;;
      -h|--help)
        usage
        return
        ;;
      *)
        keys+=("$1")
        shift
        ;;
    esac
  done

  if [[ -n "$keys_file" ]]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
      line="${line%%#*}"
      line="${line#"${line%%[![:space:]]*}"}"
      line="${line%"${line##*[![:space:]]}"}"
      [[ -z "$line" ]] && continue
      keys+=("$line")
    done < "$keys_file"
  fi

  if [[ ${#keys[@]} -eq 0 && -n "${KEY:-}" ]]; then
    keys+=("$KEY")
  fi

  if [[ ${#keys[@]} -eq 0 ]]; then
    printf '%s\n' "$(red "[error]") No API keys provided." >&2
    usage
    exit 1
  fi

  banner
  command_intro "AUDIT" "Checking metadata endpoints without generating model output."

  bold "$(format_cell "KEY" 18) $(format_cell "MODELS" 14) $(format_cell "FILES" 14) $(format_cell "CACHED" 14) $(format_cell "RISK" 12)"
  printf '\n'
  dim "$(format_cell "------------------" 18) $(format_cell "--------------" 14) $(format_cell "--------------" 14) $(format_cell "--------------" 14) $(format_cell "------------" 12)"
  printf '\n'

  local key
  local masked
  local endpoint
  local url
  local headers_file
  local body_file
  local http_code
  local raw
  local code
  local detail
  local models_code
  local files_code
  local cached_code
  local models_detail
  local files_detail
  local cached_detail
  local risk
  local exposed=0
  local critical=0

  for key in "${keys[@]}"; do
    masked="$(mask_key "$key")"

    headers_file="$(make_temp_file gkg-headers)"
    body_file="$(make_temp_file gkg-body)"
    url="$(endpoint_url models "$key")"
    http_code="$(http_get "$url" "$headers_file" "$body_file")"
    raw="$(classify_response models "$http_code" "$body_file")"
    code="${raw%%|*}"
    detail="${raw#*|}"
    models_code="$code"
    models_detail="$detail"
    cleanup_files "$headers_file" "$body_file"

    headers_file="$(make_temp_file gkg-headers)"
    body_file="$(make_temp_file gkg-body)"
    url="$(endpoint_url files "$key")"
    http_code="$(http_get "$url" "$headers_file" "$body_file")"
    raw="$(classify_response files "$http_code" "$body_file")"
    code="${raw%%|*}"
    detail="${raw#*|}"
    files_code="$code"
    files_detail="$detail"
    cleanup_files "$headers_file" "$body_file"

    headers_file="$(make_temp_file gkg-headers)"
    body_file="$(make_temp_file gkg-body)"
    url="$(endpoint_url cachedContents "$key")"
    http_code="$(http_get "$url" "$headers_file" "$body_file")"
    raw="$(classify_response cachedContents "$http_code" "$body_file")"
    code="${raw%%|*}"
    detail="${raw#*|}"
    cached_code="$code"
    cached_detail="$detail"
    cleanup_files "$headers_file" "$body_file"

    risk="$(risk_level "$models_code" "$files_code" "$cached_code")"
    [[ "$risk" != "low" ]] && exposed=$((exposed + 1))
    [[ "$risk" == "critical" ]] && critical=$((critical + 1))

    printf '%-18s ' "$masked"
    printf '%s ' "$(style_status_cell "$models_code" 14)"
    printf '%s ' "$(style_status_cell "$files_code" 14)"
    printf '%s ' "$(style_status_cell "$cached_code" 14)"
    printf '%s\n' "$(style_risk_cell "$risk" 12)"

    if [[ "$verbose" -eq 1 ]]; then
      print_detail_line "models" "$models_detail"
      print_detail_line "files" "$files_detail"
      print_detail_line "cached" "$cached_detail"
    fi
  done

  printf '\n'
  if [[ "$critical" -gt 0 ]]; then
    alert_box "critical" "${critical} key(s) allow files or cachedContents access." red
  fi
  if [[ "$exposed" -gt 0 ]]; then
    alert_box "warning" "${exposed} key(s) expose Gemini access and should be treated as high priority." yellow
  else
    alert_box "ok" "No Gemini exposure detected in this audit set." green
  fi
}

print_section_title() {
  printf '\n%s %s\n' "$(cyan ">>")" "$(bold "$1")"
}

print_http_failure() {
  local http_code="$1"
  local body_file="$2"
  printf '%s HTTP %s\n' "$(red "[error]")" "$http_code" >&2
  print_error_summary "$body_file"
}

print_file_rows() {
  local body_file="$1"
  printf '%-24s %-18s %-18s %-12s\n' "NAME" "DISPLAY" "MIME" "STATE"
  printf '%-24s %-18s %-18s %-12s\n' "------------------------" "------------------" "------------------" "------------"
  jq -r '.files[]? | [.name, (.displayName // "-"), (.mimeType // "-"), (.state // "-")] | @tsv' "$body_file" \
    | while IFS=$'\t' read -r name display mime state; do
        printf '%-24s %-18s %-18s %-12s\n' "$name" "$display" "$mime" "$state"
      done
}

print_cache_rows() {
  local body_file="$1"
  printf '%-28s %-18s %-22s\n' "NAME" "DISPLAY" "MODEL"
  printf '%-28s %-18s %-22s\n' "----------------------------" "------------------" "----------------------"
  jq -r '.cachedContents[]? | [.name, (.displayName // "-"), (.model // "-")] | @tsv' "$body_file" \
    | while IFS=$'\t' read -r name display model; do
        printf '%-28s %-18s %-22s\n' "$name" "$display" "$model"
      done
}

run_inspect() {
  require_cmd curl
  require_cmd jq

  local key=""
  local page_size=5

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--page-size)
        [[ $# -lt 2 ]] && { printf '%s\n' "$(red "[error]") Missing value for $1" >&2; exit 1; }
        page_size="$2"
        shift 2
        ;;
      -h|--help)
        usage
        return
        ;;
      *)
        break
        ;;
    esac
  done

  if [[ $# -gt 0 ]] && is_google_api_key "$1"; then
    key="$1"
    shift
  else
    key="${KEY:-}"
  fi

  if [[ -z "$key" ]]; then
    printf '%s\n' "$(red "[error]") No API key provided for inspect mode." >&2
    usage
    exit 1
  fi

  local headers_file
  local body_file
  local http_code
  local url
  local files_count
  local caches_count
  local first_file
  local first_cache

  banner
  command_intro "INSPECT" "Listing file/cache metadata and expanding the first item in each collection."
  dim "This does not download file bytes or reveal cached content bodies."
  printf '\n\n'

  print_section_title "Files List"
  headers_file="$(make_temp_file gkg-headers)"
  body_file="$(make_temp_file gkg-body)"
  url="$(endpoint_url files "$key" "$page_size")"
  http_code="$(http_get "$url" "$headers_file" "$body_file")"
  if [[ "$http_code" != "200" ]]; then
    print_http_failure "$http_code" "$body_file"
    cleanup_files "$headers_file" "$body_file"
    exit 1
  fi

  files_count="$(jq -r '(.files // []) | length' "$body_file")"
  printf '%s %s file metadata record(s) returned.\n' "$(green "[ok]")" "$files_count"
  if [[ "$files_count" -gt 0 ]]; then
    print_file_rows "$body_file"
    first_file="$(jq -r '.files[0].name // empty' "$body_file")"
  else
    printf '%s No files were listed for this key.\n' "$(dim "-")"
    first_file=""
  fi
  cleanup_files "$headers_file" "$body_file"

  if [[ -n "$first_file" ]]; then
    print_section_title "First File Metadata"
    headers_file="$(make_temp_file gkg-headers)"
    body_file="$(make_temp_file gkg-body)"
    url="$(resource_url "$first_file" "$key")"
    http_code="$(http_get "$url" "$headers_file" "$body_file")"
    if [[ "$http_code" != "200" ]]; then
      print_http_failure "$http_code" "$body_file"
      cleanup_files "$headers_file" "$body_file"
      exit 1
    fi
    jq '{name, displayName, mimeType, sizeBytes, uri, state, createTime, expirationTime, updateTime}' "$body_file"
    cleanup_files "$headers_file" "$body_file"
  fi

  print_section_title "Cached Contents List"
  headers_file="$(make_temp_file gkg-headers)"
  body_file="$(make_temp_file gkg-body)"
  url="$(endpoint_url cachedContents "$key" "$page_size")"
  http_code="$(http_get "$url" "$headers_file" "$body_file")"
  if [[ "$http_code" != "200" ]]; then
    print_http_failure "$http_code" "$body_file"
    cleanup_files "$headers_file" "$body_file"
    exit 1
  fi

  caches_count="$(jq -r '(.cachedContents // []) | length' "$body_file")"
  printf '%s %s cache metadata record(s) returned.\n' "$(green "[ok]")" "$caches_count"
  if [[ "$caches_count" -gt 0 ]]; then
    print_cache_rows "$body_file"
    first_cache="$(jq -r '.cachedContents[0].name // empty' "$body_file")"
  else
    printf '%s No cached contents were listed for this key.\n' "$(dim "-")"
    first_cache=""
  fi
  cleanup_files "$headers_file" "$body_file"

  if [[ -n "$first_cache" ]]; then
    print_section_title "First Cache Metadata"
    headers_file="$(make_temp_file gkg-headers)"
    body_file="$(make_temp_file gkg-body)"
    url="$(resource_url "$first_cache" "$key")"
    http_code="$(http_get "$url" "$headers_file" "$body_file")"
    if [[ "$http_code" != "200" ]]; then
      print_http_failure "$http_code" "$body_file"
      cleanup_files "$headers_file" "$body_file"
      exit 1
    fi
    jq '{name, displayName, model, createTime, updateTime, expireTime, usageMetadata}' "$body_file"
    cleanup_files "$headers_file" "$body_file"
  fi

  printf '\n%s cachedContents results are metadata-only; the cached body itself is not directly viewable.\n' "$(dim "Note:")"
}

append_history() {
  local history_file="$1"
  local role="$2"
  local text="$3"
  local tmp_file

  tmp_file="$(make_temp_file gkg-history)"
  jq --arg role "$role" --arg text "$text" \
    '. + [{"role": $role, "parts": [{"text": $text}]}]' \
    "$history_file" > "$tmp_file"
  mv "$tmp_file" "$history_file"
}

generate_content() {
  local key="$1"
  local model="$2"
  local history_file="$3"
  local body_file="$4"
  local payload

  payload="$(jq -c '{contents: .}' "$history_file")"
  curl -sS \
    -H 'Content-Type: application/json' \
    -o "$body_file" \
    -w '%{http_code}' \
    -d "$payload" \
    "https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${key}"
}

print_error_summary() {
  local body_file="$1"
  local reason
  local message

  reason="$(parse_error_reason "$body_file")"
  message="$(parse_error_message "$body_file")"

  [[ -n "$reason" ]] && printf '%s %s\n' "$(red "[error]")" "$reason" >&2
  if [[ -n "$message" ]]; then
    printf '%s %s\n' "$(dim "message:")" "$message" >&2
  elif has_cmd jq; then
    jq . "$body_file" >&2 || cat "$body_file" >&2
  else
    cat "$body_file" >&2
  fi
}

run_chat() {
  require_cmd curl
  require_cmd jq

  local model="$DEFAULT_MODEL"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -m|--model)
        [[ $# -lt 2 ]] && { printf '%s\n' "$(red "[error]") Missing value for $1" >&2; exit 1; }
        model="$2"
        shift 2
        ;;
      -h|--help)
        usage
        return
        ;;
      *)
        break
        ;;
    esac
  done

  local key=""
  if [[ $# -gt 0 ]] && is_google_api_key "$1"; then
    key="$1"
    shift
  else
    key="${KEY:-}"
  fi

  if [[ -z "$key" ]]; then
    printf '%s\n' "$(red "[error]") No API key provided for chat mode." >&2
    usage
    exit 1
  fi

  local history_file
  local body_file
  local http_code
  local prompt
  local reply

  history_file="$(make_temp_file gkg-history)"
  body_file="$(make_temp_file gkg-chat)"
  printf '[]\n' > "$history_file"

  banner
  command_intro "CHAT" "Model: ${model}"

  if [[ $# -gt 0 ]]; then
    prompt="$*"
    append_history "$history_file" "user" "$prompt"
    http_code="$(generate_content "$key" "$model" "$history_file" "$body_file")"
    if [[ "$http_code" != "200" ]]; then
      printf '%s Gemini request failed with HTTP %s\n' "$(red "[error]")" "$http_code" >&2
      print_error_summary "$body_file"
      cleanup_files "$history_file" "$body_file"
      exit 1
    fi

    reply="$(jq -r '[.candidates[0].content.parts[]?.text] | join("\n")' "$body_file")"
    printf '%s\n' "$reply"
    cleanup_files "$history_file" "$body_file"
    return
  fi

  dim "Interactive commands: /reset, /exit, /quit"
  printf '\n\n'

  while true; do
    printf '%s ' "$(blue "you>")"
    IFS= read -r prompt || break

    case "$prompt" in
      /exit|/quit)
        break
        ;;
      /reset)
        printf '[]\n' > "$history_file"
        printf '%s history cleared\n' "$(green "[ok]")"
        continue
        ;;
      '')
        continue
        ;;
    esac

    append_history "$history_file" "user" "$prompt"
    http_code="$(generate_content "$key" "$model" "$history_file" "$body_file")"
    if [[ "$http_code" != "200" ]]; then
      printf '%s Gemini request failed with HTTP %s\n' "$(red "[error]")" "$http_code" >&2
      print_error_summary "$body_file"
      continue
    fi

    reply="$(jq -r '[.candidates[0].content.parts[]?.text] | join("\n")' "$body_file")"
    printf '%s %s\n' "$(green "gemini>")" "$reply"
    append_history "$history_file" "model" "$reply"
  done

  cleanup_files "$history_file" "$body_file"
}

context_label() {
  local line="$1"
  case "$line" in
    *generativelanguage.googleapis.com*|*gemini*)
      printf 'gemini'
      ;;
    *maps.googleapis.com*|*gmp-map*|*DEMO_MAP_ID*)
      printf 'maps'
      ;;
    *firebase*|*appspot.com*|*firebaseio.com*)
      printf 'firebase'
      ;;
    *)
      printf 'unknown'
      ;;
  esac
}

scan_matches() {
  local target="$1"
  if has_cmd rg; then
    rg -n --no-heading --color never --pcre2 "$KEY_REGEX" "$target" 2>/dev/null || true
  else
    grep -RInE "$KEY_REGEX" "$target" 2>/dev/null || true
  fi
}

run_scan() {
  local target="${1:-.}"
  local matches
  local line
  local file
  local line_no
  local content
  local key
  local count=0

  banner
  command_intro "SCAN" "Searching local files for Google API key patterns."

  matches="$(scan_matches "$target")"
  if [[ -z "$matches" ]]; then
    printf '%s No matching API keys were found under %s\n' "$(green "[ok]")" "$target"
    return
  fi

  bold "$(format_cell "FILE" 38) $(format_cell "LINE" 8) $(format_cell "CONTEXT" 12) $(format_cell "KEY" 18)"
  printf '\n'
  dim "$(format_cell "--------------------------------------" 38) $(format_cell "--------" 8) $(format_cell "------------" 12) $(format_cell "------------------" 18)"
  printf '\n'

  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    file="${line%%:*}"
    line_no="${line#*:}"
    line_no="${line_no%%:*}"
    content="${line#*:*:}"

    key="$(printf '%s\n' "$content" | grep -oE "$KEY_REGEX" | head -n 1 || true)"
    [[ -z "$key" ]] && continue

    printf '%-38s %-8s %-12s %-18s\n' \
      "$file" \
      "$line_no" \
      "$(context_label "$content")" \
      "$(mask_key "$key")"
    count=$((count + 1))
  done <<< "$matches"

  printf '\n%s %s potential exposure(s) found.\n' "$(yellow "[warning]")" "$count"
}

run_doctor() {
  banner
  command_intro "DOCTOR" "Environment diagnostics for local execution."

  printf '%-12s %s\n' "bash" "$BASH_VERSION"
  printf '%-12s %s\n' "curl" "$(has_cmd curl && green "present" || red "missing")"
  printf '%-12s %s\n' "jq" "$(has_cmd jq && green "present" || red "missing")"
  printf '%-12s %s\n' "rg" "$(has_cmd rg && green "present" || red "missing")"
}

main() {
  local cmd="${1:-help}"
  if [[ $# -gt 0 ]]; then
    shift
  fi

  case "$cmd" in
    audit)
      run_audit "$@"
      ;;
    inspect)
      run_inspect "$@"
      ;;
    chat)
      run_chat "$@"
      ;;
    scan)
      run_scan "$@"
      ;;
    doctor)
      run_doctor
      ;;
    help|-h|--help)
      usage
      ;;
    *)
      printf '%s\n' "$(red "[error]") Unknown command: $cmd" >&2
      usage
      exit 1
      ;;
  esac
}

main "$@"
