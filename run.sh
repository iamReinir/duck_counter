#!/bin/bash

SQLITE_DB="data/duck_counter.db"
QUERY="SELECT config_value FROM config WHERE config_key='CAM_URL';"

# Run the query and store result
RESULT=$(sqlite3 "$SQLITE_DB" "$QUERY")

echo "$RESULT"