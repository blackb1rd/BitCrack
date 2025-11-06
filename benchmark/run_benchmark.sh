#!/bin/bash

# BitCrack Google Benchmark Runner
# Runs Google Benchmark tests and generates performance charts

set -e

# Configuration
BENCHMARK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$BENCHMARK_DIR")"
RESULTS_DIR="$BENCHMARK_DIR/results"
BUILD_DIR="${BUILD_DIR:-$PROJECT_ROOT/bin/build/release}"
BENCHMARK_BIN="$BUILD_DIR/bin/BitCrackBenchmark"

# Default benchmark options
BENCHMARK_MIN_TIME=${BENCHMARK_MIN_TIME:-"2s"}
BENCHMARK_FILTER=${BENCHMARK_FILTER:-""}
BENCHMARK_REPETITIONS=${BENCHMARK_REPETITIONS:-1}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print colored message
print_msg() {
    local color=$1
    shift
    echo -e "${color}$@${NC}"
}

# Check if benchmark binary exists
check_benchmark_binary() {
    if [ ! -f "$BENCHMARK_BIN" ]; then
        print_msg "$RED" "Error: Benchmark binary not found: $BENCHMARK_BIN"
        print_msg "$YELLOW" "Please build the benchmark first:"
        print_msg "$YELLOW" "  cmake --build $BUILD_DIR --target BitCrackBenchmark"
        exit 1
    fi

    if [ ! -x "$BENCHMARK_BIN" ]; then
        print_msg "$RED" "Error: Benchmark binary is not executable: $BENCHMARK_BIN"
        exit 1
    fi
}

# Check if CUDA GPU is available
check_gpu() {
    if ! command -v nvidia-smi &> /dev/null; then
        print_msg "$YELLOW" "Warning: nvidia-smi not found. GPU benchmarks may fail."
        return
    fi

    if ! nvidia-smi &> /dev/null; then
        print_msg "$YELLOW" "Warning: NVIDIA GPU not detected. Benchmarks may fail."
        return
    fi

    print_msg "$GREEN" "NVIDIA GPU detected"
}

# Create results directory
prepare_results_dir() {
    mkdir -p "$RESULTS_DIR"
    TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
    RESULT_FILE="$RESULTS_DIR/benchmark_${TIMESTAMP}.json"
}

# Get system information
get_system_info() {
    print_msg "$BLUE" "Collecting system information..."

    # Get GPU info if available
    if command -v nvidia-smi &> /dev/null; then
        GPU_INFO=$(nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader 2>/dev/null | head -1 || echo "Unknown GPU")
        print_msg "$GREEN" "GPU: $GPU_INFO"
    else
        GPU_INFO="Unknown GPU"
        print_msg "$YELLOW" "GPU: Not detected"
    fi

    # Get CPU info
    CPU_INFO=$(lscpu | grep "Model name" | cut -d':' -f2 | xargs || echo "Unknown CPU")
    print_msg "$GREEN" "CPU: $CPU_INFO"

    # Get memory info
    MEM_INFO=$(free -h | awk '/^Mem:/ {print $2}' || echo "Unknown")
    print_msg "$GREEN" "Memory: $MEM_INFO"
}

# Run Google Benchmark
run_google_benchmark() {
    print_msg "$BLUE" "Running Google Benchmark suite..."

    # Build benchmark arguments
    local args=()
    args+=("--benchmark_format=json")
    args+=("--benchmark_out=$RESULT_FILE")
    args+=("--benchmark_min_time=$BENCHMARK_MIN_TIME")

    if [ -n "$BENCHMARK_FILTER" ]; then
        args+=("--benchmark_filter=$BENCHMARK_FILTER")
    fi

    if [ "$BENCHMARK_REPETITIONS" -gt 1 ]; then
        args+=("--benchmark_repetitions=$BENCHMARK_REPETITIONS")
        args+=("--benchmark_report_aggregates_only=true")
    fi

    # Add color output if terminal supports it
    if [ -t 1 ]; then
        args+=("--benchmark_color=auto")
    fi

    print_msg "$YELLOW" "Benchmark command: $BENCHMARK_BIN ${args[*]}"
    print_msg "$YELLOW" "Saving results to: $RESULT_FILE"
    echo ""

    # Run the benchmark (show output in real-time, but filter verbose CUDA logs)
    "$BENCHMARK_BIN" "${args[@]}" 2>&1 | grep -v "^\[20" || true

    # Check if benchmark succeeded
    if [ $? -eq 0 ] && [ -f "$RESULT_FILE" ]; then
        # Add git metadata to the JSON result file
        add_git_metadata
        print_msg "$GREEN" "Benchmark completed successfully!"
        return 0
    else
        print_msg "$RED" "Benchmark failed or was interrupted"
        return 1
    fi
}

# Add git commit metadata to benchmark results
add_git_metadata() {
    if [ ! -f "$RESULT_FILE" ]; then
        return
    fi
    
    # Get git information
    local git_commit=""
    local git_branch=""
    local git_dirty="false"
    
    if command -v git &> /dev/null && [ -d "$PROJECT_ROOT/.git" ]; then
        git_commit=$(git -C "$PROJECT_ROOT" rev-parse --short HEAD 2>/dev/null || echo "unknown")
        git_branch=$(git -C "$PROJECT_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
        
        # Check if working directory is dirty
        if ! git -C "$PROJECT_ROOT" diff-index --quiet HEAD -- 2>/dev/null; then
            git_dirty="true"
        fi
    fi
    
    # Use jq to add git metadata to the context section if available
    if command -v jq &> /dev/null && [ -n "$git_commit" ]; then
        local temp_file="${RESULT_FILE}.tmp"
        jq --arg commit "$git_commit" \
           --arg branch "$git_branch" \
           --arg dirty "$git_dirty" \
           '.context.git_commit = $commit | .context.git_branch = $branch | .context.git_dirty = ($dirty == "true")' \
           "$RESULT_FILE" > "$temp_file" && mv "$temp_file" "$RESULT_FILE"
        
        print_msg "$GREEN" "Git metadata added: $git_branch@$git_commit$([ "$git_dirty" = "true" ] && echo " (dirty)" || echo "")"
    fi
}

# Display benchmark summary
show_summary() {
    if [ ! -f "$RESULT_FILE" ]; then
        print_msg "$YELLOW" "No results file found"
        return
    fi

    print_msg "$BLUE" "Benchmark Summary:"
    echo ""

    # Check if jq is available for JSON parsing
    if command -v jq &> /dev/null; then
        # Extract and display key metrics
        jq -r '.benchmarks[] | "\(.name): \(.["Keys/s"] / 1e9 | round / 100 * 100 / 10) GKeys/s (\(.real_time | round / 100 * 100 / 10) ms)"' "$RESULT_FILE" 2>/dev/null | while read -r line; do
            print_msg "$GREEN" "  $line"
        done
    else
        print_msg "$YELLOW" "  Install jq for detailed summary: sudo apt-get install jq"
        print_msg "$GREEN" "  Results saved to: $RESULT_FILE"
    fi
    echo ""
}

# Create a latest summary JSON symlink
create_latest_summary() {
    print_msg "$BLUE" "Creating latest summary link..."

    LATEST_FILE="$RESULTS_DIR/LATEST.json"

    # Create symlink to latest result
    ln -sf "benchmark_${TIMESTAMP}.json" "$LATEST_FILE"

    print_msg "$GREEN" "Latest results: $LATEST_FILE -> benchmark_${TIMESTAMP}.json"
}

# Generate HTML chart
generate_chart() {
    local chart_script="$BENCHMARK_DIR/generate_gbench_chart.sh"

    if [ ! -f "$chart_script" ]; then
        print_msg "$YELLOW" "Chart generator not found: $chart_script"
        return
    fi

    if [ ! -x "$chart_script" ]; then
        chmod +x "$chart_script"
    fi

    print_msg "$BLUE" "Generating HTML chart..."

    if "$chart_script"; then
        print_msg "$GREEN" "Chart generated: $RESULTS_DIR/benchmark_chart.html"
    else
        print_msg "$YELLOW" "Warning: Chart generation failed"
    fi
}

# Main function
main() {
    print_msg "$GREEN" "=== BitCrack Google Benchmark Runner ==="
    echo ""

    # Check prerequisites
    check_benchmark_binary
    check_gpu

    # Prepare for benchmark run
    prepare_results_dir
    get_system_info
    echo ""

    # Run Google Benchmark
    if run_google_benchmark; then
        # Create latest summary
        create_latest_summary

        # Show summary
        show_summary

        # Generate HTML chart
        generate_chart

        print_msg "$GREEN" ""
        print_msg "$GREEN" "=== Benchmark Complete ==="
        print_msg "$GREEN" "Results: $RESULT_FILE"
        print_msg "$GREEN" "Latest:  $RESULTS_DIR/LATEST.json"
        print_msg "$GREEN" "Chart:   $RESULTS_DIR/benchmark_chart.html"

        # Suggest viewing chart
        if [ -f "$RESULTS_DIR/benchmark_chart.html" ]; then
            print_msg "$BLUE" ""
            print_msg "$BLUE" "View chart with: xdg-open $RESULTS_DIR/benchmark_chart.html"
        fi
    else
        print_msg "$RED" "Benchmark failed!"
        exit 1
    fi
}

# Show help
show_help() {
    cat << EOF
BitCrack Google Benchmark Runner

Usage: $0 [options]

Options:
    -h, --help              Show this help message
    -f, --filter PATTERN    Filter benchmarks by name (regex)
    -t, --min-time TIME     Minimum time per benchmark (default: 2s)
    -r, --repetitions N     Number of repetitions (default: 1)
    --build-dir DIR         Path to build directory (default: bin/build/release)

Environment Variables:
    BENCHMARK_MIN_TIME      Minimum time per benchmark (e.g., 1s, 5s, 10s)
    BENCHMARK_FILTER        Filter benchmarks by name pattern
    BENCHMARK_REPETITIONS   Number of times to repeat each benchmark
    BUILD_DIR               Path to build directory

Examples:
    # Run all benchmarks with defaults
    $0

    # Run only GPU step benchmarks
    $0 --filter BM_GPUStep

    # Run with longer duration for more accurate results
    $0 --min-time 5s

    # Run with repetitions for statistical analysis
    $0 --repetitions 5

    # Run specific benchmarks with custom build
    BUILD_DIR=bin/build/debug $0 --filter "BM_GPU.*" --min-time 1s

    # Quick test run
    $0 --filter BM_GPUStep --min-time 1s

Available Benchmarks:
    BM_SmallKeyspace        - Small keyspace search (2^20 keys)
    BM_MediumKeyspace       - Medium keyspace search (2^28 keys)
    BM_GPUInitialization    - GPU initialization overhead
    BM_GPUStep              - Raw GPU throughput per iteration
    BM_GPUConfig/*          - Different GPU configurations

EOF
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -f|--filter)
            BENCHMARK_FILTER="$2"
            shift 2
            ;;
        -t|--min-time)
            BENCHMARK_MIN_TIME="$2"
            shift 2
            ;;
        -r|--repetitions)
            BENCHMARK_REPETITIONS="$2"
            shift 2
            ;;
        --build-dir)
            BUILD_DIR="$2"
            BENCHMARK_BIN="$BUILD_DIR/bin/BitCrackBenchmark"
            shift 2
            ;;
        *)
            print_msg "$RED" "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Run main function
main
