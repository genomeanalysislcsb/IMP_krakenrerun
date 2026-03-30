#!/usr/bin/env bash
set -euo pipefail

SAMPLES_TSV="${1:-samples.multiple.tsv}"
SCRIPT="${SCRIPT:-run_kraken_taxonomy_clean_final_v6.sh}"

THREADS="${THREADS:-32}"
CONFIDENCE="${CONFIDENCE:-0.0}"
MIN_HIT_GROUPS="${MIN_HIT_GROUPS:-2}"
STAGE_MODE="${STAGE_MODE:-symlink}"
BRACKEN_LEVELS="${BRACKEN_LEVELS:-K P C O F G S}"
BRACKEN_MIN_READS="${BRACKEN_MIN_READS:-10}"
READ_LENGTH="${READ_LENGTH:-150}"

RUN_BRACKEN="${RUN_BRACKEN:-1}"
REPORT_MINIMIZER="${REPORT_MINIMIZER:-1}"
MEMORY_MAPPING="${MEMORY_MAPPING:-0}"

KRAKENDB="${KRAKENDB:-/work/projects/imp/db/imp3/k2_core_nt_20250609}"
COMBINE_KREPORTS="${COMBINE_KREPORTS:-/work/projects/imp/imp3/submodules/KrakenTools/combine_kreports.py}"
FILTER_SCRIPT="${FILTER_SCRIPT:-/work/projects/imp/imp3/workflow/scripts/filter_kraken_report.py}"

if [[ ! -f "$SAMPLES_TSV" ]]; then
  echo "ERROR: samples TSV not found: $SAMPLES_TSV" >&2
  exit 1
fi

if [[ ! -x "$SCRIPT" && ! -f "$SCRIPT" ]]; then
  echo "ERROR: workflow script not found: $SCRIPT" >&2
  exit 1
fi

run_sample() {
    local sample="$1"
    local type="$2"
    local project_root="$3"
    local reads_r1="$4"
    local reads_r2="$5"
    local reads_se="$6"
    local rrna_r1="$7"
    local rrna_r2="$8"
    local rrna_se="$9"
    local srna_se="${10}"
    local assembly="${11}"

    [[ -z "$sample" ]] && return 0
    [[ "$sample" =~ ^# ]] && return 0

    echo "# Running ${sample} (${type})"

    local sample_root
    if [[ "$(basename "$project_root")" == "$sample" ]]; then
        sample_root="$project_root"
    else
        sample_root="$project_root/$sample"
    fi

    local log_dir="${sample_root}/log_cluster_jobs/${type}"
    mkdir -p "$log_dir"

    local db_name
    db_name="$(basename "$KRAKENDB")"
    local log_file="${log_dir}/${sample}.${type}.${db_name}.workflow.log"

    cmd=(
        bash "$SCRIPT"
        --sample "$sample"
        --type "$type"
        --krakendb "$KRAKENDB"
        --project-root "$project_root"
        --threads "$THREADS"
        --confidence "$CONFIDENCE"
        --min-hit-groups "$MIN_HIT_GROUPS"
        --stage-mode "$STAGE_MODE"
        --bracken-levels "$BRACKEN_LEVELS"
        --bracken-min-reads "$BRACKEN_MIN_READS"
        --read-length "$READ_LENGTH"
        --combine-kreports "$COMBINE_KREPORTS"
        --filter-script "$FILTER_SCRIPT"
    )

    [[ "$RUN_BRACKEN" == "1" ]] && cmd+=(--run-bracken)
    [[ "$REPORT_MINIMIZER" == "1" ]] && cmd+=(--report-minimizer)
    [[ "$MEMORY_MAPPING" == "1" ]] && cmd+=(--memory-mapping)

    [[ -n "$reads_r1" ]] && cmd+=(--reads-r1 "$reads_r1")
    [[ -n "$reads_r2" ]] && cmd+=(--reads-r2 "$reads_r2")
    [[ -n "$reads_se" ]] && cmd+=(--reads-se "$reads_se")
    [[ -n "$rrna_r1" ]] && cmd+=(--rrna-r1 "$rrna_r1")
    [[ -n "$rrna_r2" ]] && cmd+=(--rrna-r2 "$rrna_r2")
    [[ -n "$rrna_se" ]] && cmd+=(--rrna-se "$rrna_se")
    [[ -n "$srna_se" ]] && cmd+=(--srna-se "$srna_se")
    [[ -n "$assembly" ]] && cmd+=(--assembly "$assembly")

    #printf 'CMD:'
    printf ' %q' "${cmd[@]}"
    printf '\n'

    #"${cmd[@]}" > "$log_file" 2>&1
}

# skip header, preserve empty trailing fields
{
  IFS= read -r _header || true
  while IFS=$'\t' read -r sample type project_root reads_r1 reads_r2 reads_se rrna_r1 rrna_r2 rrna_se srna_se assembly; do
    run_sample \
      "$sample" "$type" "$project_root" \
      "$reads_r1" "$reads_r2" "$reads_se" \
      "$rrna_r1" "$rrna_r2" "$rrna_se" \
      "$srna_se" "$assembly"
  done
} < "$SAMPLES_TSV"
