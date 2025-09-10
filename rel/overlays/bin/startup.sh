#!/bin/sh

# Check if database exists in /app/data, if not copy it
if [ ! -f /app/data/lisan_arab_merged.sqlite ]; then
    echo "Database not found in /app/data, copying from /app..."
    if [ -f /app/lisan_arab_merged.sqlite ]; then
        cp /app/lisan_arab_merged.sqlite /app/data/
        echo "Database copied successfully"
    else
        echo "ERROR: No database file found!"
    fi
else
    echo "Database already exists in /app/data"
    # Check if the database has the lisan table
    if ! sqlite3 /app/data/lisan_arab_merged.sqlite "SELECT COUNT(*) FROM sqlite_master WHERE type='table' AND name='lisan';" 2>/dev/null | grep -q "1"; then
        echo "Database is corrupted or empty, restoring from backup..."
        if [ -f /app/lisan_arab_merged.sqlite ]; then
            cp /app/lisan_arab_merged.sqlite /app/data/
            echo "Database restored successfully"
        fi
    fi
fi

# Set the environment variable for the database path
export DATABASE_PATH=/app/data/lisan_arab_merged.sqlite

# Start the application
exec /app/bin/elixir_phoenix_simple start