#!/bin/bash

# ============================================================
#  recon.sh - Web directory bruteforce with dirb & gobuster
# ============================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

OUTPUT_DIR=""
BASENAME=""

# ---------- Auto-detect wordlist ----------
WORDLIST_FILENAME="directory-list-2.3-medium.txt"
WORDLIST=""

SEARCH_PATHS=(
    "/usr/share/seclists/Discovery/Web-Content/${WORDLIST_FILENAME}"
    "/usr/share/SecLists/Discovery/Web-Content/${WORDLIST_FILENAME}"
    "/opt/seclists/Discovery/Web-Content/${WORDLIST_FILENAME}"
    "/opt/SecLists/Discovery/Web-Content/${WORDLIST_FILENAME}"
    "$HOME/SecLists/Discovery/Web-Content/${WORDLIST_FILENAME}"
    "$HOME/seclists/Discovery/Web-Content/${WORDLIST_FILENAME}"
)

for p in "${SEARCH_PATHS[@]}"; do
    if [[ -f "$p" ]]; then
        WORDLIST="$p"
        break
    fi
done

if [[ -z "$WORDLIST" ]]; then
    FOUND=$(find /usr /opt "$HOME" -iname "$WORDLIST_FILENAME" 2>/dev/null | head -1)
    [[ -n "$FOUND" ]] && WORDLIST="$FOUND"
fi

# ---------- Usage ----------
usage() {
    echo -e "${BOLD}Usage:${NC} $0 <IP_ADDRESS> [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -p, --port PORT       Target port (default: 80)"
    echo "  -s, --ssl             Use HTTPS instead of HTTP"
    echo "  -w, --wordlist PATH   Custom wordlist path"
    echo "  -o, --output DIR      Output directory (skips prompt)"
    echo "  -n, --name BASENAME   Output file base name (skips prompt)"
    echo "  -h, --help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 10.10.10.10"
    echo "  $0 10.10.10.10 -p 8080 -s"
    echo "  $0 10.10.10.10 -o ~/labs/results -n machine1"
    exit 1
}

# ---------- Dependency check ----------
check_deps() {
    local missing=()
    for cmd in dirb gobuster; do
        if ! command -v "$cmd" &>/dev/null; then
            missing+=("$cmd")
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        echo -e "${RED}[!] Missing required tools: ${missing[*]}${NC}"
        echo "    Install with: sudo apt install ${missing[*]}"
        exit 1
    fi

    if [[ -z "$WORDLIST" || ! -f "$WORDLIST" ]]; then
        echo -e "${RED}[!] Wordlist not found: ${WORDLIST_FILENAME}${NC}"
        echo "    Searched common paths — none found."
        echo "    Fix options:"
        echo "      1. Install SecLists : sudo apt install seclists"
        echo "      2. Custom path      : $0 <IP> -w /path/to/wordlist.txt"
        exit 1
    fi
}

# ---------- Argument parsing ----------
if [[ $# -lt 1 ]]; then
    usage
fi

TARGET_IP="$1"
shift

PORT=80
SSL=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -p|--port)      PORT="$2";       shift 2 ;;
        -s|--ssl)       SSL=true;        shift   ;;
        -w|--wordlist)  WORDLIST="$2";   shift 2 ;;
        -o|--output)    OUTPUT_DIR="$2"; shift 2 ;;
        -n|--name)      BASENAME="$2";   shift 2 ;;
        -h|--help)      usage ;;
        *) echo -e "${RED}[!] Unknown option: $1${NC}"; usage ;;
    esac
done

# Build base URL
if $SSL; then
    BASE_URL="https://${TARGET_IP}:${PORT}"
else
    BASE_URL="http://${TARGET_IP}:${PORT}"
fi

# Validate target
if ! [[ "$TARGET_IP" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$|^[a-zA-Z0-9.-]+$ ]]; then
    echo -e "${RED}[!] Invalid target: $TARGET_IP${NC}"
    exit 1
fi

# ---------- Banner ----------
echo -e "${CYAN}${BOLD}"
echo "╔══════════════════════════════════════════╗"
echo "║           recon.sh - Web Enum            ║"
echo "╚══════════════════════════════════════════╝"
echo -e "${NC}"
echo -e "  ${BOLD}Target  :${NC} $TARGET_IP"
echo -e "  ${BOLD}URL     :${NC} $BASE_URL"
echo -e "  ${BOLD}Port    :${NC} $PORT"
echo -e "  ${BOLD}SSL     :${NC} $SSL"
echo -e "  ${BOLD}Wordlist:${NC} $WORDLIST"
echo ""

check_deps

# ---------- Interactive output prompts ----------
# Prompt for output directory if not set via flag
if [[ -z "$OUTPUT_DIR" ]]; then
    echo -e "${MAGENTA}${BOLD}[?] Where should output be saved?${NC}"
    echo -e "    ${BOLD}Default:${NC} ./recon_output  (press Enter to accept)"
    read -rp "    Path: " INPUT_DIR
    if [[ -z "$INPUT_DIR" ]]; then
        OUTPUT_DIR="./recon_output"
    else
        # Expand ~ manually since read doesn't expand it
        OUTPUT_DIR="${INPUT_DIR/#\~/$HOME}"
    fi
fi

# Prompt for base filename if not set via flag
if [[ -z "$BASENAME" ]]; then
    TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
    DEFAULT_NAME="${TARGET_IP}_${TIMESTAMP}"
    echo ""
    echo -e "${MAGENTA}${BOLD}[?] What should the output files be named?${NC}"
    echo -e "    ${BOLD}Default:${NC} ${DEFAULT_NAME}  (press Enter to accept)"
    echo -e "    Files will be saved as: dirb_<name>.txt and gobuster_<name>.txt"
    read -rp "    Name: " INPUT_NAME
    if [[ -z "$INPUT_NAME" ]]; then
        BASENAME="$DEFAULT_NAME"
    else
        # Sanitize: replace spaces with underscores, strip special chars
        BASENAME=$(echo "$INPUT_NAME" | tr ' ' '_' | tr -cd '[:alnum:]_.-')
    fi
fi

# Finalise paths
mkdir -p "$OUTPUT_DIR"
DIRB_OUT="${OUTPUT_DIR}/dirb_${BASENAME}.txt"
GOBUSTER_OUT="${OUTPUT_DIR}/gobuster_${BASENAME}.txt"

echo ""
echo -e "  ${BOLD}Output dir :${NC} $OUTPUT_DIR"
echo -e "  ${BOLD}dirb file  :${NC} dirb_${BASENAME}.txt"
echo -e "  ${BOLD}gobuster   :${NC} gobuster_${BASENAME}.txt"
echo ""

# Warn if files already exist
OVERWRITE_OK=true
for f in "$DIRB_OUT" "$GOBUSTER_OUT"; do
    if [[ -f "$f" ]]; then
        echo -e "${YELLOW}[!] File already exists: $f${NC}"
        OVERWRITE_OK=false
    fi
done

if ! $OVERWRITE_OK; then
    read -rp "    Overwrite? [y/N]: " CONFIRM
    if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
        echo -e "${RED}[!] Aborted.${NC}"
        exit 1
    fi
fi

echo ""

# ---------- Progress bar engine ----------
BAR_WIDTH=40
TOTAL_LINES=$(grep -c '' "$WORDLIST" 2>/dev/null || echo 1)

draw_bar() {
    local pct=$1
    local color=$2
    local label=$3
    local hits=$4
    local elapsed=$5
    local filled=$(( pct * BAR_WIDTH / 100 ))
    local empty=$(( BAR_WIDTH - filled ))
    local bar=""
    for ((i=0; i<filled; i++)); do bar+="█"; done
    for ((i=0; i<empty;  i++)); do bar+="░"; done
    printf "\r  ${color}${BOLD}%-10s${NC} [${color}%s${NC}] %3d%%  hits: %-4s  elapsed: %ss  " \
        "$label" "$bar" "$pct" "$hits" "$elapsed"
}

# run_with_progress <total> <color> <label> <logfile> <cmd> [args...]
run_with_progress() {
    local total=$1
    local color=$2
    local label=$3
    local logfile=$4
    shift 4

    local count=0
    local hits=0
    local pct=0
    local start
    start=$(date +%s)

    "$@" 2>&1 | while IFS= read -r line; do
        echo "$line" >> "$logfile"
        count=$(( count + 1 ))
        pct=$(( count * 100 / total ))
        [[ $pct -gt 100 ]] && pct=100
        if [[ "$line" == "+"* || "$line" =~ ^/[^\ ] ]]; then
            hits=$(( hits + 1 ))
        fi
        local now elapsed
        now=$(date +%s)
        elapsed=$(( now - start ))
        draw_bar "$pct" "$color" "$label" "$hits" "$elapsed"
    done

    local end elapsed
    end=$(date +%s)
    elapsed=$(( end - start ))
    draw_bar 100 "$color" "$label" "done" "$elapsed"
    echo ""
}

# ---------- dirb ----------
echo -e "${GREEN}${BOLD}[*] Starting dirb...${NC}"
echo -e "    Output : $DIRB_OUT"
echo -e "    Words  : $TOTAL_LINES"
echo ""

run_with_progress "$TOTAL_LINES" "$GREEN" "dirb" "$DIRB_OUT" \
    dirb "$BASE_URL" "$WORDLIST" -r

echo -e "${GREEN}[+] dirb complete → ${DIRB_OUT}${NC}"
echo ""

# ---------- gobuster ----------
echo -e "${YELLOW}${BOLD}[*] Starting gobuster...${NC}"
echo -e "    Output : $GOBUSTER_OUT"
echo -e "    Words  : $TOTAL_LINES"
echo ""

run_with_progress "$TOTAL_LINES" "$YELLOW" "gobuster" "$GOBUSTER_OUT" \
    gobuster dir \
        -u "$BASE_URL" \
        -w "$WORDLIST" \
        -t 50 \
        -x php,html,txt,bak,zip \
        --no-error

echo -e "${YELLOW}[+] gobuster complete → ${GOBUSTER_OUT}${NC}"
echo ""

# ---------- Summary ----------
echo -e "${CYAN}${BOLD}[*] Scan Summary${NC}"
echo "──────────────────────────────────────────"

DIRB_HITS=$(grep -c "^+" "$DIRB_OUT" 2>/dev/null || echo 0)
GOBUSTER_HITS=$(grep -c "^/" "$GOBUSTER_OUT" 2>/dev/null || echo 0)

echo -e "  dirb    hits : ${GREEN}${DIRB_HITS}${NC}"
echo -e "  gobuster hits: ${YELLOW}${GOBUSTER_HITS}${NC}"
echo ""
echo -e "  ${BOLD}dirb    →${NC} $DIRB_OUT"
echo -e "  ${BOLD}gobuster →${NC} $GOBUSTER_OUT"
echo ""
echo -e "${BOLD}Done!${NC}"
