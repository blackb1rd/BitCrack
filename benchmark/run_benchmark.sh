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

    # Run the benchmark (capture exit code)
    local exit_code=0
    "$BENCHMARK_BIN" "${args[@]}" 2>&1 | grep -v "^\[20" || exit_code=$?

    # Check if benchmark succeeded and file is valid JSON
    if [ -f "$RESULT_FILE" ]; then
        # Validate JSON file
        if command -v jq &> /dev/null; then
            if ! jq empty "$RESULT_FILE" 2>/dev/null; then
                print_msg "$RED" "Error: Benchmark output is invalid or incomplete JSON"
                print_msg "$YELLOW" "The benchmark may have crashed. Check the error output above."
                print_msg "$YELLOW" "Removing corrupted file: $RESULT_FILE"
                rm -f "$RESULT_FILE"
                return 1
            fi
        fi

        # Add git metadata to the JSON result file
        add_git_metadata
        print_msg "$GREEN" "Benchmark completed successfully!"
        return 0
    else
        print_msg "$RED" "Benchmark failed - no output file generated"
        print_msg "$YELLOW" "The benchmark may have crashed. Check the error output above."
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
        if jq --arg commit "$git_commit" \
           --arg branch "$git_branch" \
           --arg dirty "$git_dirty" \
           '.context.git_commit = $commit | .context.git_branch = $branch | .context.git_dirty = ($dirty == "true")' \
           "$RESULT_FILE" > "$temp_file"; then
            mv "$temp_file" "$RESULT_FILE"
            print_msg "$GREEN" "Git metadata added: $git_branch@$git_commit$([ "$git_dirty" = "true" ] && echo " (dirty)" || echo "")"
        else
            # Clean up temp file on error
            rm -f "$temp_file"
            print_msg "$YELLOW" "Warning: Failed to add git metadata"
        fi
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

# Generate HTML chart from all benchmark results
generate_chart() {
    local output_file="$RESULTS_DIR/benchmark_chart.html"

    print_msg "$BLUE" "Generating HTML chart..."

    # Check if Python and jq are available
    if ! command -v python3 &> /dev/null; then
        print_msg "$YELLOW" "Warning: python3 not found. Skipping chart generation."
        return 1
    fi

    if ! command -v jq &> /dev/null; then
        print_msg "$YELLOW" "Warning: jq not found. Skipping chart generation."
        return 1
    fi

    # Generate HTML template
    cat > "$output_file" << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>BitCrack Benchmark Results</title>
    <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.0/dist/chart.umd.min.js"></script>
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            padding: 20px;
        }
        .container {
            max-width: 1400px;
            margin: 0 auto;
            background: white;
            border-radius: 12px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
            overflow: hidden;
        }
        .header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 40px;
            text-align: center;
        }
        .header h1 {
            font-size: 36px;
            margin-bottom: 10px;
            font-weight: 700;
        }
        .header .subtitle {
            font-size: 16px;
            opacity: 0.9;
        }
        .content {
            padding: 40px;
        }
        .chart-section {
            margin-bottom: 40px;
        }
        .chart-title {
            font-size: 24px;
            font-weight: 600;
            color: #333;
            margin-bottom: 20px;
            padding-bottom: 10px;
            border-bottom: 3px solid #667eea;
        }
        .chart-container {
            position: relative;
            height: 400px;
            background: #f9f9f9;
            border-radius: 8px;
            padding: 20px;
        }
        .stats-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
            gap: 20px;
            margin-top: 40px;
        }
        .stat-card {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 25px;
            border-radius: 10px;
            box-shadow: 0 4px 15px rgba(0,0,0,0.1);
            transition: transform 0.2s;
        }
        .stat-card:hover {
            transform: translateY(-5px);
        }
        .stat-label {
            font-size: 14px;
            opacity: 0.9;
            margin-bottom: 10px;
            text-transform: uppercase;
            letter-spacing: 1px;
        }
        .stat-value {
            font-size: 32px;
            font-weight: bold;
        }
        .stat-unit {
            font-size: 16px;
            opacity: 0.8;
            margin-left: 5px;
        }
        .footer {
            margin-top: 40px;
            padding-top: 20px;
            border-top: 1px solid #eee;
            color: #666;
            font-size: 14px;
            text-align: center;
        }
        .badge {
            display: inline-block;
            padding: 5px 15px;
            background: #36A2EB;
            color: white;
            border-radius: 20px;
            font-size: 12px;
            font-weight: 600;
            margin-right: 10px;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🚀 BitCrack GPU Benchmark</h1>
            <div class="subtitle">Performance Analysis & Tracking</div>
        </div>

        <div class="content">
            <div class="chart-section">
                <h2 class="chart-title">Keys/Second Performance</h2>
                <div class="chart-container">
                    <canvas id="performanceChart"></canvas>
                </div>
            </div>

            <div class="chart-section">
                <h2 class="chart-title">Execution Time Comparison</h2>
                <div class="chart-container">
                    <canvas id="timeChart"></canvas>
                </div>
            </div>

            <div id="statsGrid" class="stats-grid"></div>

            <div class="footer">
                <span class="badge">Google Benchmark</span>
                <span class="badge">CUDA Accelerated</span>
                <br><br>
                Generated: <span id="timestamp"></span>
            </div>
        </div>
    </div>

    <script>
        document.getElementById('timestamp').textContent = new Date().toLocaleString();

        // Chart configuration
        const chartConfig = {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: {
                    position: 'top',
                    labels: {
                        font: { size: 12, weight: 'bold' },
                        padding: 15
                    }
                },
                tooltip: {
                    mode: 'index',
                    intersect: false,
                    backgroundColor: 'rgba(0,0,0,0.8)',
                    padding: 12,
                    titleFont: { size: 14, weight: 'bold' },
                    bodyFont: { size: 13 },
                    callbacks: {
                        afterTitle: function(context) {
                            if (context.length > 0 && benchmarkData.git_metadata) {
                                const idx = context[0].dataIndex;
                                const git = benchmarkData.git_metadata[idx];
                                if (git && Object.keys(git).length > 0) {
                                    let info = [];
                                    if (git.branch) {
                                        info.push('Branch: ' + git.branch);
                                    }
                                    if (git.dirty) {
                                        info.push('⚠ Working directory has uncommitted changes');
                                    }
                                    return info.length > 0 ? info : null;
                                }
                            }
                            return null;
                        },
                        label: function(context) {
                            let label = context.dataset.label || '';
                            if (label) {
                                label += ': ';
                            }
                            if (context.parsed.y !== null) {
                                if (context.dataset.label.includes('Keys')) {
                                    label += (context.parsed.y / 1e9).toFixed(2) + ' GKeys/s';
                                } else {
                                    label += context.parsed.y.toFixed(3) + ' ms';
                                }
                            }
                            return label;
                        }
                    }
                }
            },
            scales: {
                y: {
                    beginAtZero: true,
                    grid: {
                        color: 'rgba(0, 0, 0, 0.05)'
                    },
                    ticks: {
                        font: { size: 11 }
                    }
                },
                x: {
                    grid: {
                        display: false
                    },
                    ticks: {
                        font: { size: 11 }
                    }
                }
            }
        };

        const benchmarkData = BENCHMARK_DATA_PLACEHOLDER;

        const perfCtx = document.getElementById('performanceChart').getContext('2d');
        new Chart(perfCtx, {
            type: 'line',
            data: {
                labels: benchmarkData.labels,
                datasets: benchmarkData.keysPerSecond
            },
            options: {
                ...chartConfig,
                scales: {
                    ...chartConfig.scales,
                    y: {
                        ...chartConfig.scales.y,
                        title: {
                            display: true,
                            text: 'Keys/Second',
                            font: { size: 14, weight: 'bold' }
                        },
                        ticks: {
                            callback: function(value) {
                                return (value / 1e9).toFixed(1) + ' G';
                            }
                        }
                    }
                }
            }
        });

        const timeCtx = document.getElementById('timeChart').getContext('2d');
        new Chart(timeCtx, {
            type: 'bar',
            data: {
                labels: benchmarkData.labels,
                datasets: benchmarkData.executionTime
            },
            options: {
                ...chartConfig,
                scales: {
                    ...chartConfig.scales,
                    y: {
                        ...chartConfig.scales.y,
                        title: {
                            display: true,
                            text: 'Time (ms)',
                            font: { size: 14, weight: 'bold' }
                        }
                    }
                }
            }
        });

        const statsGrid = document.getElementById('statsGrid');
        if (benchmarkData.stats) {
            benchmarkData.stats.forEach(stat => {
                const card = document.createElement('div');
                card.className = 'stat-card';
                card.innerHTML = '<div class="stat-label">' + stat.label + '</div>' +
                    '<div class="stat-value">' + stat.value +
                    '<span class="stat-unit">' + stat.unit + '</span></div>';
                statsGrid.appendChild(card);
            });
        }
    </script>
</body>
</html>
EOF

    # Extract data from all JSON files and inject into HTML
    python3 << PYINJECT
import json
import glob
import os

results_dir = "${RESULTS_DIR}"
output_file = "${output_file}"

json_files = sorted(glob.glob(os.path.join(results_dir, 'benchmark_*.json')))

if not json_files:
    print("No benchmark files found")
    exit(1)

labels = []
git_metadata = []
datasets_keys = {}
datasets_time = {}
all_stats = {}

colors = ['#FF6384', '#36A2EB', '#FFCE56', '#4BC0C0', '#9966FF', '#FF9F40']

for idx, filepath in enumerate(json_files):
    try:
        with open(filepath, 'r') as f:
            data = json.load(f)

        filename = os.path.basename(filepath)
        if 'benchmark_' in filename:
            ts_str = filename.replace('benchmark_', '').replace('.json', '')
            if len(ts_str) >= 15 and '_' in ts_str:
                date_part = ts_str[:8]
                time_part = ts_str[9:15]
                label = f"{date_part[:4]}-{date_part[4:6]}-{date_part[6:8]} {time_part[:2]}:{time_part[2:4]}"
            else:
                label = data.get('context', {}).get('date', f'Run {idx+1}')
        else:
            label = f'Run {idx+1}'

        # Add git metadata
        context = data.get('context', {})
        git_commit = context.get('git_commit', '')
        git_branch = context.get('git_branch', '')
        git_dirty = context.get('git_dirty', False)

        git_info = {}
        if git_commit:
            label += f" ({git_commit})"
            git_info['commit'] = git_commit
        if git_branch:
            git_info['branch'] = git_branch
        if git_dirty:
            git_info['dirty'] = git_dirty

        git_metadata.append(git_info)
        labels.append(label)

        for bench in data.get('benchmarks', []):
            name = bench.get('name', 'Unknown')
            keys_per_sec = bench.get('Keys/s')
            real_time = bench.get('real_time', 0)

            # Skip benchmarks without valid Keys/s data
            if keys_per_sec is None or keys_per_sec == 0:
                continue

            if name not in datasets_keys:
                datasets_keys[name] = {
                    'label': f'{name}',
                    'data': [],
                    'borderColor': colors[len(datasets_keys) % len(colors)],
                    'backgroundColor': colors[len(datasets_keys) % len(colors)] + '33',
                    'tension': 0.3,
                    'fill': True,
                    'spanGaps': True  # Connect line across null values
                }
            datasets_keys[name]['data'].append(keys_per_sec)

            if name not in datasets_time:
                datasets_time[name] = {
                    'label': name,
                    'data': [],
                    'backgroundColor': colors[len(datasets_time) % len(colors)],
                    'borderColor': colors[len(datasets_time) % len(colors)],
                    'borderWidth': 2
                }
            datasets_time[name]['data'].append(real_time)

            if name not in all_stats:
                all_stats[name] = {'max_keys': 0, 'min_time': float('inf')}
            all_stats[name]['max_keys'] = max(all_stats[name]['max_keys'], keys_per_sec)
            all_stats[name]['min_time'] = min(all_stats[name]['min_time'], real_time)

    except Exception as e:
        print(f"Error processing {filepath}: {e}")
        continue

# Pad all datasets to have the same length as labels
max_len = len(labels)
for dataset in datasets_keys.values():
    while len(dataset['data']) < max_len:
        dataset['data'].append(None)  # Use None for missing data points

for dataset in datasets_time.values():
    while len(dataset['data']) < max_len:
        dataset['data'].append(None)

stats = []
for name, data in all_stats.items():
    stats.append({
        'label': f'{name} - Peak Performance',
        'value': f'{data["max_keys"]/1e9:.2f}',
        'unit': 'GKeys/s'
    })
    stats.append({
        'label': f'{name} - Best Time',
        'value': f'{data["min_time"]:.3f}',
        'unit': 'ms'
    })

output = {
    'labels': labels,
    'git_metadata': git_metadata,
    'keysPerSecond': list(datasets_keys.values()),
    'executionTime': list(datasets_time.values()),
    'stats': stats
}

# Read HTML and replace placeholder
with open(output_file, 'r') as f:
    html = f.read()

html = html.replace('BENCHMARK_DATA_PLACEHOLDER', json.dumps(output))

with open(output_file, 'w') as f:
    f.write(html)

print(f"✅ Chart generated: {output_file}")
print(f"📊 Processed {len(json_files)} benchmark files")
PYINJECT

    if [ $? -eq 0 ]; then
        print_msg "$GREEN" "Chart generated: $output_file"
        return 0
    else
        print_msg "$YELLOW" "Warning: Chart generation failed"
        return 1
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
