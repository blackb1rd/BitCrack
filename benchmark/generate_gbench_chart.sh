#!/usr/bin/env bash
# Generate HTML chart from Google Benchmark JSON results

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULTS_DIR="${SCRIPT_DIR}/results"
OUTPUT_FILE="${RESULTS_DIR}/benchmark_chart.html"

# Check if jq is available
if ! command -v jq &> /dev/null; then
    echo "Error: jq is required for JSON parsing"
    echo "Install with: sudo apt-get install jq"
    exit 1
fi

# Find all Google Benchmark JSON files
JSON_FILES=$(find "$RESULTS_DIR" -name "benchmark_*.json" -type f | sort)

if [ -z "$JSON_FILES" ]; then
    echo "Error: No benchmark JSON files found in $RESULTS_DIR"
    exit 1
fi

# Extract benchmark data and prepare for Chart.js
echo "Processing benchmark files..."

# Initialize arrays for datasets
declare -A benchmark_data
declare -a timestamps
declare -a labels

# Process each JSON file
for file in $JSON_FILES; do
    if ! jq -e '.benchmarks' "$file" > /dev/null 2>&1; then
        echo "Skipping invalid file: $file"
        continue
    fi

    # Extract timestamp from filename or context
    filename=$(basename "$file")
    timestamp=$(echo "$filename" | grep -oP '\d{8}_\d{6}' || echo "unknown")

    # Format timestamp for display
    if [ "$timestamp" != "unknown" ]; then
        display_time="${timestamp:0:4}-${timestamp:4:2}-${timestamp:6:2} ${timestamp:9:2}:${timestamp:11:2}"
    else
        display_time=$(jq -r '.context.date // "Unknown"' "$file")
    fi

    timestamps+=("$timestamp")
    labels+=("$display_time")

    # Extract each benchmark result
    jq -r '.benchmarks[] | "\(.name)|\(.["Keys/s"] // 0)|\(.cpu_time)|\(.real_time)|\(.iterations)"' "$file" | while IFS='|' read -r name keys_per_sec cpu_time real_time iterations; do
        if [ ! -z "$name" ]; then
            # Store data point
            key="${name}"
            if [ -z "${benchmark_data[$key]}" ]; then
                benchmark_data[$key]="$keys_per_sec"
            else
                benchmark_data[$key]="${benchmark_data[$key]},$keys_per_sec"
            fi
        fi
    done
done

# Generate HTML with Chart.js
cat > "$OUTPUT_FILE" << 'EOF'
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
        // Timestamp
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

        // This will be populated by the shell script
        const benchmarkData = BENCHMARK_DATA_PLACEHOLDER;

        // Create performance chart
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

        // Create time chart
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

        // Generate statistics cards
        const statsGrid = document.getElementById('statsGrid');
        if (benchmarkData.stats) {
            benchmarkData.stats.forEach(stat => {
                const card = document.createElement('div');
                card.className = 'stat-card';
                card.innerHTML = `
                    <div class="stat-label">${stat.label}</div>
                    <div class="stat-value">
                        ${stat.value}
                        <span class="stat-unit">${stat.unit}</span>
                    </div>
                `;
                statsGrid.appendChild(card);
            });
        }
    </script>
</body>
</html>
EOF

# Now extract actual data from JSON files and inject into HTML
echo "Extracting benchmark data..."

# Build JavaScript data structure
cat > /tmp/benchmark_data.js << 'JSDATA'
{
    "labels": [],
    "keysPerSecond": [],
    "executionTime": [],
    "stats": []
}
JSDATA

# Process files and build data arrays
python3 << 'PYTHON_SCRIPT'
import json
import glob
import os
from datetime import datetime

results_dir = os.path.join(os.path.dirname(__file__), 'results')
json_files = sorted(glob.glob(os.path.join(results_dir, 'benchmark_*.json')))

labels = []
datasets_keys = {}
datasets_time = {}
all_stats = {}

colors = ['#FF6384', '#36A2EB', '#FFCE56', '#4BC0C0', '#9966FF', '#FF9F40', '#FF6384', '#C9CBCF']

for idx, filepath in enumerate(json_files):
    try:
        with open(filepath, 'r') as f:
            data = json.load(f)

        # Extract timestamp from filename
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

        # Add git commit if available
        git_commit = data.get('context', {}).get('git_commit', '')
        if git_commit:
            label += f" ({git_commit})"

        labels.append(label)

        # Process benchmarks
        for bench in data.get('benchmarks', []):
            name = bench.get('name', 'Unknown')
            keys_per_sec = bench.get('Keys/s', 0)
            real_time = bench.get('real_time', 0)

            # Store keys/sec data
            if name not in datasets_keys:
                datasets_keys[name] = {
                    'label': f'{name} (Keys/s)',
                    'data': [],
                    'borderColor': colors[len(datasets_keys) % len(colors)],
                    'backgroundColor': colors[len(datasets_keys) % len(colors)] + '33',
                    'tension': 0.3,
                    'fill': True
                }
            datasets_keys[name]['data'].append(keys_per_sec)

            # Store execution time data
            if name not in datasets_time:
                datasets_time[name] = {
                    'label': name,
                    'data': [],
                    'backgroundColor': colors[len(datasets_time) % len(colors)],
                    'borderColor': colors[len(datasets_time) % len(colors)],
                    'borderWidth': 2
                }
            datasets_time[name]['data'].append(real_time)

            # Collect stats
            if name not in all_stats:
                all_stats[name] = {'max_keys': 0, 'min_time': float('inf'), 'runs': 0}
            all_stats[name]['max_keys'] = max(all_stats[name]['max_keys'], keys_per_sec)
            all_stats[name]['min_time'] = min(all_stats[name]['min_time'], real_time)
            all_stats[name]['runs'] += 1

    except Exception as e:
        print(f"Error processing {filepath}: {e}")
        continue

# Build stats array
stats = []
for name, data in all_stats.items():
    stats.append({
        'label': f'{name} - Peak',
        'value': f'{data["max_keys"]/1e9:.2f}',
        'unit': 'GKeys/s'
    })

# Pad datasets to same length
max_len = len(labels)
for dataset in datasets_keys.values():
    while len(dataset['data']) < max_len:
        dataset['data'].append(0)
for dataset in datasets_time.values():
    while len(dataset['data']) < max_len:
        dataset['data'].append(0)

output = {
    'labels': labels,
    'keysPerSecond': list(datasets_keys.values()),
    'executionTime': list(datasets_time.values()),
    'stats': stats
}

print(json.dumps(output, indent=2))
PYTHON_SCRIPT

# Inject data into HTML
python3 << PYINJECT
import json
import sys

# Read the generated data
output_file = "${OUTPUT_FILE}"

# Read HTML template
with open(output_file, 'r') as f:
    html = f.read()

# Generate benchmark data from JSON files
import glob
import os

results_dir = "${RESULTS_DIR}"
json_files = sorted(glob.glob(os.path.join(results_dir, 'benchmark_*.json')))

labels = []
git_metadata = []  # Store git info for tooltips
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

        # Add git commit if available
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
            keys_per_sec = bench.get('Keys/s', 0)
            real_time = bench.get('real_time', 0)

            if name not in datasets_keys:
                datasets_keys[name] = {
                    'label': f'{name}',
                    'data': [],
                    'borderColor': colors[len(datasets_keys) % len(colors)],
                    'backgroundColor': colors[len(datasets_keys) % len(colors)] + '33',
                    'tension': 0.3,
                    'fill': True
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
        continue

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

# Replace placeholder
html = html.replace('BENCHMARK_DATA_PLACEHOLDER', json.dumps(output))

# Write updated HTML
with open(output_file, 'w') as f:
    f.write(html)

print(f"Chart generated: {output_file}")
PYINJECT

echo "✅ Chart generated successfully: $OUTPUT_FILE"
echo "📊 Processed ${#JSON_FILES[@]} benchmark files"
