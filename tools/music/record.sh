#!/bin/sh
# Record what the game actually plays, headless (OpenAL Soft's wave writer), for
# music previews. Usage: tools/music/record.sh out.wav seconds [ENV=value ...]
# e.g. tools/music/record.sh /tmp/rain.wav 30 FL_WEATHER=rain FL_MUSICMIX=core=1,lead=1
out=$1; secs=$2; shift 2
conf=$(mktemp); printf "[general]\ndrivers=wave\n[wave]\nfile=%s\n" "$out" > "$conf"
env ALSOFT_CONF="$conf" FL_FRESH=1 FL_STATE=play FL_LEVEL=${FL_LEVEL:-1} FL_SEED=${FL_SEED:-5} FL_DIFF=${FL_DIFF:-1} \
    FL_QUIT_AFTER="$secs" "$@" xvfb-run -a love . 2>&1 | grep -E "^Error|\.lua:[0-9]+:" | head -5
rm -f "$conf"
