#!/bin/sh

# env values
DB=$SQLITE_DB
INPUT=$CV_OUTPUT
OUTPUT=$FFMPEG_OUTPUT
WORKING_DIR=$VIDEO_DIR
VID_FORM=$VIDEO_FORMAT

# Get config from sqlfile
SECTION_LENGTH_QUERY="SELECT config_value FROM config WHERE config_key='FOOTAGE_SECTION_LENGTH_MIN';"
LENGTH_QUERY="SELECT config_value FROM config WHERE config_key='FRAME_WIDTH';"
WIDTH_QUERY="SELECT config_value FROM config WHERE config_key='FRAME_LENGTH';"

# Run the query and store result
SECTION_LENGTH=$(sqlite3 "$DB" "$SECTION_LENGTH_QUERY")
FRAME_LENGTH=$(sqlite3 "$DB" "$LENGTH_QUERY")
FRAME_WIDTH=$(sqlite3 "$DB" "$WIDTH_QUERY")

if [ -z "$FRAME_LENGTH" ] || [ -z "$FRAME_WIDTH" ]; then
    echo "FRAME_LENGTH and FRAME_WIDTH not set in db"
    exit 1
fi

echo "URL : $CAM_URL"
echo "SL : $SECTION_LENGTH"
echo "FRAME_LENGTH : $FRAME_LENGTH"
echo "FRAME_WIDTH : $FRAME_WIDTH"

cd $WORKING_DIR

# consume the CV output
exec 2>&1
exec ffmpeg \
    -use_wallclock_as_timestamps 1 \
    -f rawvideo \
    -pixel_format bgr24 \
    -video_size ${FRAME_WIDTH}x${FRAME_LENGTH} \
    -i ${INPUT} \
    -c:v libx264 -preset veryfast -crf 23 \
    -an -f tee -map 0:v "[f=segment:segment_time=${SECTION_LENGTH}:reset_timestamps=1:strftime=1]${VID_FORM}|[f=hls:hls_time=2:hls_list_size=5:hls_flags=delete_segments]${OUTPUT}"
