#!/bin/bash

# URL Content Fetcher Service Starter
# Default port: 8086

PORT=${PORT:-8086}
HOST=${HOST:-0.0.0.0}

echo "========================================"
echo "URL Content Fetcher Service"
echo "========================================"
echo "Host: $HOST"
echo "Port: $PORT"
echo "========================================"

# Function to check if port is in use
check_port() {
    lsof -i :$PORT > /dev/null 2>&1
    return $?
}

# Function to kill process on port
kill_port() {
    echo "Port $PORT is already in use."
    echo "Finding process using port $PORT..."
    
    # Get the PID of the process using the port
    PID=$(lsof -t -i :$PORT 2>/dev/null)
    
    if [ -n "$PID" ]; then
        echo "Found process with PID: $PID"
        echo "Killing process $PID..."
        kill -9 $PID 2>/dev/null
        
        # Verify the port is now free
        sleep 1
        if check_port; then
            echo "Warning: Could not free port $PORT"
            exit 1
        else
            echo "Port $PORT is now free."
        fi
    else
        echo "No process found on port $PORT"
    fi
}

# Check if port is in use
if check_port; then
    kill_port
fi

echo "Starting URL Content Fetcher service..."
echo "========================================"

# Start the service
cd "$(dirname "$0")"
python -m uvicorn app.main:app --host $HOST --port $PORT --reload

echo "========================================"
echo "Service stopped."