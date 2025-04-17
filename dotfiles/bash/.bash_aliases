alias rebash='source ~/.bashrc'
function kate { nohup kate "$@" >/dev/null 2>&1 & }
function draw { nohup drawio "$@" >/dev/null 2>&1 & }
function arduino { nohup arduino "$@" >/dev/null 2>&1 & }

alias ea='kate ~/.bash_aliases'
alias erc='kate ~/.bashrc'
alias ecr='kate ~/.codex/rules/default.rules'
alias ecc='kate ~/.codex/config.toml'
alias edit_aliases='ea'
alias edit_rc='erc'
alias show_aliases='cat ~/.bash_aliases'

alias gb='git branch'
alias glf='git log --follow'
alias gco='git checkout'
alias gs='git status'
alias ga='git add'
alias gd='git diff'

alias ports='dmesg | grep tty'
alias pproc='ps -ax | grep python'
alias cvenv='source ~/venv/cvenv/bin/activate'
alias gvenv='source ~/venv/gui_venv/bin/activate'
alias acli='arduino-cli'
alias putty='putty -fn "Monospace 10"'
alias putty1='putty -load esp1'
alias putty2='putty -load esp2'
alias pc='picocom -b 115200 "$port"'
alias get_idf='source "$HOME/esp/esp-idf/export.sh"'
alias espidf='get_idf'
alias idf='idf.py'
alias iflash='idf.py -p "$port" flash monitor'
alias iflash1='idf.py -p "$port1" flash monitor'

# Hardware operations are explicit commands initiated by the operator.
alias candown='sudo ip link set down can0'
alias candown1='sudo ip link set down can1'
alias canup250='candown && sudo ip link set can0 type can loopback off bitrate 250000 && sudo ip link set up can0 && sudo ip link set dev can0 txqueuelen 128'
alias canup500='candown && sudo ip link set can0 type can loopback off bitrate 500000 && sudo ip link set up can0 && sudo ip link set dev can0 txqueuelen 128'
alias can1up250='candown1 && sudo ip link set can1 type can loopback off bitrate 250000 && sudo ip link set up can1 && sudo ip link set dev can1 txqueuelen 128'
alias canstats='ip -details -statistics link show can0'
alias vcanup='sudo ip link add dev vcan0 type vcan && sudo ip link set up vcan0'

alias bdown='sudo systemctl stop bluetooth.service'
alias bup='sudo systemctl start bluetooth.service'
alias br='sudo systemctl restart bluetooth.service'

candbc() {
    python3 -m cantools monitor -b socketcan -c can0 "$1"
}

crop() {
    convert "$1" -fuzz 5% -trim +repage -bordercolor white -border 10 "$1"
}

fn() {
    find . -name "*$1*"
}

espmon() {
    local device="${1:-$port}"
    if [[ "$device" =~ ^[0-9]+$ && "$port" =~ ^(.*[^0-9])[0-9]+$ ]]; then
        device="${BASH_REMATCH[1]}$device"
    fi
    idf.py -p "$device" monitor
}

# Native USB CDC is the default for the ESP32-C3; pass an FQBN for other boards.
cpl() {
    arduino-cli compile --fqbn "${2:-$esp32c3:CDCOnBoot=cdc}" "$1"
}

upl() {
    arduino-cli upload -p "$port" --fqbn "${2:-$esp32c3:CDCOnBoot=cdc}" "$1" &&
        picocom -b 115200 "$port"
}

xc() {
    cpl "$@" && upl "$@"
}

xc1() {
    arduino-cli compile -b "$esp32c3" "$1" &&
        arduino-cli upload -b "$esp32c3" -p "$port1" "$1" &&
        picocom -b 115200 "$port1"
}

xc2() {
    arduino-cli compile -b "$esp32c3" "$1" &&
        arduino-cli upload -b "$esp32c3" -p "$port2" "$1" &&
        picocom -b 115200 "$port2"
}

tst() {
    upl "$@"
}

tst1() {
    arduino-cli upload -b "$esp32c3" -p "$port1" "$1" &&
        picocom -b 115200 "$port1"
}

tst2() {
    arduino-cli upload -b "$esp32c3" -p "$port2" "$1" &&
        picocom -b 115200 "$port2"
}

gr() {
    grep -i -r "$1"
}

glg() {
    git log --all --grep="$1"
}
