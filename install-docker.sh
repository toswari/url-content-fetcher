#!/bin/bash

# URL Content Fetcher - Docker Installation Script
# Builds and installs the Docker image for the URL Content Fetcher service

set -e

# Configuration
IMAGE_NAME="${DOCKER_IMAGE_NAME:-url-content-fetcher}"
IMAGE_TAG="${DOCKER_IMAGE_TAG:-latest}"
CONTAINER_NAME="${DOCKER_CONTAINER_NAME:-url-content-fetcher}"
HOST_PORT="${HOST_PORT:-8086}"
CONTAINER_PORT="${CONTAINER_PORT:-8086}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print banner
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}URL Content Fetcher - Docker Installer${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Function to print status
print_status() {
    echo -e "${YELLOW}>>> $1${NC}"
}

print_success() {
    echo -e "${GREEN}>>> $1${NC}"
}

print_error() {
    echo -e "${RED}>>> $1${NC}"
}

# Check if Docker is installed
check_docker() {
    print_status "Checking Docker installation..."
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed. Please install Docker first."
        echo "Visit: https://docs.docker.com/get-docker/"
        exit 1
    fi
    print_success "Docker is installed: $(docker --version)"
}

# Check if Docker daemon is running
check_docker_daemon() {
    print_status "Checking Docker daemon..."
    if ! docker info &> /dev/null; then
        print_error "Docker daemon is not running. Please start Docker Desktop or the Docker service."
        exit 1
    fi
    print_success "Docker daemon is running"
}

# Stop and remove existing container
cleanup_container() {
    print_status "Checking for existing container..."
    if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        print_status "Stopping existing container..."
        docker stop "${CONTAINER_NAME}" 2>/dev/null || true
        print_status "Removing existing container..."
        docker rm "${CONTAINER_NAME}" 2>/dev/null || true
        print_success "Cleaned up existing container"
    else
        print_status "No existing container found"
    fi
}

# Remove existing image (optional)
cleanup_image() {
    print_status "Checking for existing image..."
    if docker images --format '{{.Repository}}:{{.Tag}}' | grep -q "^${IMAGE_NAME}:${IMAGE_TAG}$"; then
        print_status "Removing existing image..."
        docker rmi "${IMAGE_NAME}:${IMAGE_TAG}" 2>/dev/null || true
        print_success "Cleaned up existing image"
    else
        print_status "No existing image found"
    fi
}

# Build Docker image
build_image() {
    print_status "Building Docker image: ${IMAGE_NAME}:${IMAGE_TAG}"
    echo ""
    
    docker build -t "${IMAGE_NAME}:${IMAGE_TAG}" .
    
    if [ $? -eq 0 ]; then
        echo ""
        print_success "Docker image built successfully!"
        docker images "${IMAGE_NAME}:${IMAGE_TAG}"
    else
        print_error "Failed to build Docker image"
        exit 1
    fi
}

# Run Docker container
run_container() {
    print_status "Starting Docker container..."
    echo ""
    
    docker run -d \
        --name "${CONTAINER_NAME}" \
        -p "${HOST_PORT}:${CONTAINER_PORT}" \
        -e PORT="${CONTAINER_PORT}" \
        -e HOST="0.0.0.0" \
        --restart unless-stopped \
        "${IMAGE_NAME}:${IMAGE_TAG}"
    
    if [ $? -eq 0 ]; then
        print_success "Docker container started successfully!"
        echo ""
        echo -e "${GREEN}========================================${NC}"
        echo -e "${GREEN}Service is running!${NC}"
        echo -e "${GREEN}========================================${NC}"
        echo "Container Name: ${CONTAINER_NAME}"
        echo "Image: ${IMAGE_NAME}:${IMAGE_TAG}"
        echo "Port: ${HOST_PORT}:${CONTAINER_PORT}"
        echo ""
        echo "Access the service:"
        echo "  - API:        http://localhost:${HOST_PORT}"
        echo "  - Swagger UI: http://localhost:${HOST_PORT}/docs"
        echo "  - ReDoc:      http://localhost:${HOST_PORT}/redoc"
        echo ""
        echo "Useful commands:"
        echo "  - View logs:     docker logs -f ${CONTAINER_NAME}"
        echo "  - Stop:          docker stop ${CONTAINER_NAME}"
        echo "  - Start:         docker start ${CONTAINER_NAME}"
        echo "  - Restart:       docker restart ${CONTAINER_NAME}"
        echo "  - Remove:        docker rm -f ${CONTAINER_NAME}"
        echo -e "${GREEN}========================================${NC}"
    else
        print_error "Failed to start Docker container"
        exit 1
    fi
}

# Wait for service to be ready
wait_for_service() {
    print_status "Waiting for service to be ready..."
    local max_attempts=30
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if curl -s -o /dev/null -w "%{http_code}" "http://localhost:${HOST_PORT}/" | grep -q "200"; then
            print_success "Service is ready!"
            return 0
        fi
        sleep 1
        attempt=$((attempt + 1))
    done
    
    print_error "Service did not become ready in time"
    return 1
}

# Main execution
main() {
    check_docker
    check_docker_daemon
    cleanup_container
    cleanup_image
    build_image
    run_container
    wait_for_service
    
    echo ""
    print_success "Installation complete!"
}

# Run main function
main