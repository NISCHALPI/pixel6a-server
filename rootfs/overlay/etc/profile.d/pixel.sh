# Tab completes the pixel command
if [ -n "$BASH_VERSION" ]; then
  _pixel() {
    local w=${COMP_WORDS[COMP_CWORD]} o
    case "${COMP_WORDS[*]:1:COMP_CWORD-1}" in
      '') o='status test history logs services wifi charge screen speed time name password keys update restart off help';;
      status) o='--watch --json';; test) o=full;; services) o=restart;; charge) o='on off';; screen) o='on off networks system';; speed) o=gpu;; keys) o='add remove';; update) o=now;;
      logs) o='problems all last kernel screen battery wifi usb logins updates docker topics';;
      time) o='zone format sync server set';; 'time format') o='12 24';; 'time sync') o='on off';; 'time server') o=default;; 'time zone') o=$(timedatectl list-timezones);;
      'services restart') o=$(systemctl list-units --type=service --no-legend --plain | awk '{sub(/\.service$/,"",$1); print $1}');;
    esac
    COMPREPLY=($(compgen -W "$o" -- "$w"))
  }
  complete -F _pixel pixel
fi
