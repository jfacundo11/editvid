#!/bin/bash

SCREENSHOTS="/storage/emulated/0/Pictures/Screenshots"
OUTPUT_DIR="/storage/emulated/0/Movies"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${BOLD}${GREEN}  EDITVID — Portrait to Landscape${RESET}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""

echo -e "${CYAN}Latest recordings:${RESET}"
echo ""
mapfile -t VIDEOS < <(ls -lt "$SCREENSHOTS"/*.mp4 2>/dev/null | head -5 | awk '{print $NF}')

if [ ${#VIDEOS[@]} -eq 0 ]; then
  echo -e "${RED}ERROR: No MP4 files found in Screenshots.${RESET}"
  exit 1
fi

for i in "${!VIDEOS[@]}"; do
  echo -e "  ${YELLOW}$((i+1)))${RESET} $(basename "${VIDEOS[$i]}")"
done

echo ""
read -r -p "$(echo -e ${YELLOW}Pick a number [1-${#VIDEOS[@]}]: ${RESET})" PICK

if ! [[ "$PICK" =~ ^[0-9]+$ ]] || [ "$PICK" -lt 1 ] || [ "$PICK" -gt ${#VIDEOS[@]} ]; then
  echo -e "${RED}ERROR: Invalid selection.${RESET}"
  exit 1
fi

INPUT="${VIDEOS[$((PICK-1))]}"
echo ""
echo -e "${GREEN}Selected:${RESET} $(basename "$INPUT")"

echo ""
echo -e "${CYAN}Rotation:${RESET}"
echo -e "  ${YELLOW}1)${RESET} Counter-clockwise (default)"
echo -e "  ${YELLOW}2)${RESET} Clockwise"
read -r -p "$(echo -e ${YELLOW}Choose [1/2] \(default 1\): ${RESET})" ROT_CHOICE
case "$ROT_CHOICE" in
  2) TRANSPOSE="transpose=1" ;;
  *) TRANSPOSE="transpose=2" ;;
esac

echo ""
echo -e "${CYAN}Fill mode:${RESET}"
echo -e "  ${YELLOW}1)${RESET} Blur background fill (recommended)"
echo -e "  ${YELLOW}2)${RESET} Black bars"
echo -e "  ${YELLOW}3)${RESET} Crop to fill"
read -r -p "$(echo -e ${YELLOW}Choose [1/2/3] \(default 1\): ${RESET})" FILL_CHOICE
case "$FILL_CHOICE" in
  2) VF="$TRANSPOSE,scale=1920:1080:force_original_aspect_ratio=decrease,pad=1920:1080:(ow-iw)/2:(oh-ih)/2,format=yuv420p" ;;
  3) VF="$TRANSPOSE,scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,format=yuv420p" ;;
  *) VF="$TRANSPOSE,split[original][blur];[blur]scale=1920:1080,gblur=sigma=20[blurred];[original]scale=1920:1080:force_original_aspect_ratio=decrease[scaled];[blurred][scaled]overlay=(W-w)/2:(H-h)/2,format=yuv420p" ;;
esac

BASENAME=$(basename "$INPUT" .mp4)
OUTPUT="$OUTPUT_DIR/${BASENAME}_landscape.mp4"

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${BOLD}  Processing...${RESET}"
echo -e "${CYAN}  Input :${RESET} $(basename "$INPUT")"
echo -e "${CYAN}  Output:${RESET} $(basename "$OUTPUT")"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""

ffmpeg -i "$INPUT" \
  -vf "$VF" \
  -r 25 \
  -fps_mode cfr \
  -video_track_timescale 25 \
  -c:v libx264 \
  -profile:v high \
  -b:v 5000k \
  -c:a aac \
  -b:a 192k \
  -ar 48000 \
  -ac 2 \
  "$OUTPUT"

if [ $? -eq 0 ]; then
  echo ""
  echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
  echo -e "${BOLD}${GREEN}  DONE: $(basename "$OUTPUT")${RESET}"
  echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
  am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE \
    -d "file://$OUTPUT" 2>/dev/null
  echo -e "${CYAN}  Media scan triggered. Open VN → Movies.${RESET}"
else
  echo ""
  echo -e "${RED}ERROR: FFmpeg failed.${RESET}"
fi
