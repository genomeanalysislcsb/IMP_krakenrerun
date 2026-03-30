# Kraken Taxonomy Rerun Workflow

A bash-based pipeline for running taxonomic classification on metagenomic and metatranscriptomic samples using Kraken2 and Bracken.

## Overview

This workflow runs Kraken2 taxonomic classification on:
- **Metagenomic (MG)** reads and assemblies
- **Metatranscriptomic (MT)** reads (including rRNA-enriched reads) and assemblies
- **Small RNA (sRNA)** reads
- **Assemblies** from each sample type

The pipeline also supports Bracken abundance estimation, combined report generation, and taxonomic filtering.

## Project Structure

```
krakenrerun/
├── run_all_samples.sh                    # Wrapper to run workflow on multiple samples
├── run_kraken_taxonomy_clean_final_v6.sh # Main workflow script
├── samples.tsv                           # Sample configuration (TSV format)
├── samples.multiple.tsv                  # Alternative sample configuration
├── kraken_env.yml                        # Conda environment specification
├── SETUP                                 # Initial setup instructions
├── README                                # Project documentation
├── Makefile / perl scripts               # Utility scripts
└── imp/                                  # Sample directories (populated after runs)
    ├── BHC01/ BHC05/ ... BHC32/         # Samples from collection BHC
    ├── BRC01/ BRC02/ ... BRC28/         # Samples from collection BRC
    ├── BRL01/ BRL02/ ... BRL32/         # Samples from collection BRL
    ├── KHC01/ KHC02/ ... KHC30/         # Samples from collection KHC
    ├── KPC01/ KPC02/ ... KPC31/         # Samples from collection KPC
    └── KPL01/ KPL02/ ... KPL31/         # Samples from collection KPL
```

Within each sample directory:
```
${SAMPLE}/
├── Analysis/
│   └── taxonomy/
│       ├── kraken_${KRAKENDB}/
│       │   ├── mg/          # Metagenomic Kraken results
│       │   ├── mt/          # Metatranscriptomic Kraken results
│       │   └── ...
│       └── bracken_${KRAKENDB}/
│           ├── mg/          # Metagenomic Bracken results
│           ├── mt/          # Metatranscriptomic Bracken results
│           └── ...
├── Assembly/                # Assembly files (FASTA)
├── Preprocessing/           # Raw preprocessed sequencing files (FASTQ)
├── Stats/                   # Statistics by sample type
├── logs_cluster_jobs/       # Workflow execution logs
└── status/
    └── logs/                # Checkpoint logs
```

## Quick Start

### 1. Set Up Environment

```bash
# Create the conda environment from the provided specification
conda env create -f kraken_env.yml
conda activate kraken_taxonomy
```

### 2. Prepare Input Configuration

The pipeline requires a TSV file with sample metadata. Each row specifies:

| Column | Example | Description |
|--------|---------|-------------|
| sample | BHC01 | Sample name/identifier |
| type | mg, mt, sRNA-Int | Analysis type (metagenomic, metatranscriptomic, small RNA, etc.) |
| project_root | /path/to/krakenrerun | Root project directory |
| reads_r1 | /path/to/mg.r1.fq.gz | Forward read file (MG/MT) |
| reads_r2 | /path/to/mg.r2.fq.gz | Reverse read file (MG/MT) |
| reads_se | /path/to/mg.se.fq.gz | Single-end reads (optional) |
| rrna_r1 | /path/to/mt.r1.rrna.fq.gz | rRNA-enriched forward reads (MT only) |
| rrna_r2 | /path/to/mt.r2.rrna.fq.gz | rRNA-enriched reverse reads (MT only) |
| rrna_se | /path/to/mt.se.rrna.fq.gz | rRNA-enriched single-end reads (MT only) |
| srna_se | /path/to/srna.se.fq.gz | Small RNA single-end reads (optional) |
| assembly | /path/to/assembly.fa.gz | Assembly FASTA file |

Example `samples.tsv`:
```
sample	type	project_root	reads_r1	reads_r2	reads_se	rrna_r1	rrna_r2	rrna_se	srna_se	assembly
BHC01	mg	/path/to/krakenrerun	/path/to/mg.r1.fq.gz	/path/to/mg.r2.fq.gz	/path/to/mg.se.fq.gz					/path/to/assembly.fa.gz
BHC01	mt	/path/to/krakenrerun	...
```

### 3. Run Single Sample

```bash
bash run_kraken_taxonomy_clean_final_v6.sh \
  --sample BHC01 \
  --type mg \
  --krakendb /work/projects/imp/db/imp3/k2_core_nt_20250609 \
  --project-root /path/to/krakenrerun \
  --threads 32 \
  --run-bracken
```

### 4. Run All Samples (Batch Mode)

```bash
# Basic run with defaults
bash run_all_samples.sh samples.tsv

# With custom parameters
THREADS=16 \
BRACKEN_LEVELS="K P C O F G S" \
KRAKENDB=/path/to/kraken_db \
bash run_all_samples.sh samples.tsv
```

## Configuration

### Main Script Parameters

The main script `run_kraken_taxonomy_clean_final_v6.sh` accepts:

```
REQUIRED:
  --sample SAMPLE                Sample name
  --type TYPE                    Analysis type (mg|mt|mgmt|sRNA-Int|sRNA-Ext)
  --krakendb PATH                Path to Kraken2 database
  --project-root PATH            Project root directory

INPUT FILES (optional):
  --reads-r1 FILE                Forward reads (paired-end)
  --reads-r2 FILE                Reverse reads (paired-end)
  --reads-se FILE                Single-end reads
  --rrna-r1 FILE                 rRNA-enriched forward reads
  --rrna-r2 FILE                 rRNA-enriched reverse reads
  --rrna-se FILE                 rRNA-enriched single-end reads
  --srna-se FILE                 Small RNA reads

ASSEMBLY:
  --assembly FILE                Assembly FASTA file

KRAKEN2 OPTIONS:
  --threads N                    Number of threads (default: 1)
  --confidence NUM               Confidence threshold (default: 0.0)
  --min-hit-groups N             Minimum hit groups (default: 2)
  --memory-mapping               Enable memory-mapped DB

BRACKEN OPTIONS:
  --run-bracken                  Enable Bracken abundance estimation
  --bracken-levels STR           Bracken taxonomy levels (default: "K P C O F G S")
  --bracken-min-reads N          Bracken minimum reads (default: 10)
  --read-length N                Read length for Bracken (default: 150)

REPORTING:
  --report-minimizer             Generate minimized reports
  --combine-kreports PATH        Path to combine_kreports.py
  --filter-script PATH           Path to filter_kraken_report.py
  --stage-mode MODE              File staging mode (symlink|copy, default: symlink)
```

### Wrapper Script Environment Variables

```bash
SAMPLES_TSV         # Input samples file (default: samples.tsv)
SCRIPT              # Workflow script to run (default: run_kraken_taxonomy_clean_final_v6.sh)
THREADS             # Parallel threads (default: 32)
CONFIDENCE          # Kraken2 confidence threshold (default: 0.0)
MIN_HIT_GROUPS      # Kraken2 min-hit-groups (default: 2)
STAGE_MODE          # File staging: symlink or copy (default: symlink)
BRACKEN_LEVELS      # Bracken levels (default: "K P C O F G S")
BRACKEN_MIN_READS   # Bracken minimum reads (default: 10)
READ_LENGTH         # Read length for Bracken (default: 150)
RUN_BRACKEN         # Enable Bracken (default: 1)
REPORT_MINIMIZER    # Minimize reports (default: 1)
MEMORY_MAPPING      # DB memory mapping (default: 0)
KRAKENDB            # Kraken database path (default: /work/projects/imp/db/imp3/k2_core_nt_20250609)
COMBINE_KREPORTS    # combine_kreports.py path
FILTER_SCRIPT       # filter_kraken_report.py path
```

## Workflow Details

### Input Handling

The pipeline stages input files into the sample's directory structure using either symlinks (default, recommended for large files) or file copies.

Expected preprocessed input directory structure:
```
${sample}/Preprocessing/
├── mg.r1.preprocessed.fq.gz         # Metagenomic forward
├── mg.r2.preprocessed.fq.gz         # Metagenomic reverse
├── mg.se.preprocessed.fq.gz         # Metagenomic single-end
├── mt.r1.preprocessed.fq.gz         # Metatranscriptomic forward
├── mt.r2.preprocessed.fq.gz         # Metatranscriptomic reverse
├── mt.se.preprocessed.fq.gz         # Metatranscriptomic single-end
├── mt.r1.trimmed.rrna.fq.gz         # rRNA-enriched forward
├── mt.r2.trimmed.rrna.fq.gz         # rRNA-enriched reverse
└── mt.se.trimmed.rrna.fq.gz         # rRNA-enriched single-end

${sample}/Assembly/
├── mg.assembly.merged.fa            # Metagenomic assembly
├── mt.assembly.merged.fa            # Metatranscriptomic assembly
└── mgmt.assembly.merged.fa          # Combined assembly
```

### Output Files

**Kraken2 Outputs** (per sample × type):
- `kraken.report` – Kraken taxonomic report
- `kraken.output` – Detailed Kraken assignments
- Assembly: `kraken_assembly.report`, `kraken_assembly.output`

**Bracken Outputs** (if enabled):
- `bracken.report` – Species-level abundance
- Bracken results at requested levels (default: K P C O F G S)

**Combined/Filtered Reports**:
- Combined PE and SE reports
- Filtered taxonomic assignments
- Minimized (compact) reports

**Logs**:
- `${sample_root}/log_cluster_jobs/${type}/${sample}.${type}.workflow.log`
- `${sample_root}/status/logs/checkpoints.${type}.log`

## Conda Environment

The required tools are specified in `kraken_env.yml`:

```yaml
name: kraken_taxonomy
channels:
  - conda-forge
  - bioconda
  - defaults

dependencies:
  - python=3.11
  - kraken2=2.1.3
  - bracken=2.9
  - seqkit
  - pigz
  - parallel
  - samtools
  - bedtools
  - pandas
  - numpy
  - krakentools
```

### Install

```bash
conda env create -f kraken_env.yml
conda activate kraken_taxonomy
```

## Usage Examples

### Example 1: Run MG for Single Sample

```bash
bash run_kraken_taxonomy_clean_final_v6.sh \
  --sample BHC01 \
  --type mg \
  --krakendb /work/projects/imp/db/imp3/k2_core_nt_20250609 \
  --project-root /mnt/scratch/users/pmay/imp/krakenrerun \
  --reads-r1 /path/to/mg.r1.fq.gz \
  --reads-r2 /path/to/mg.r2.fq.gz \
  --reads-se /path/to/mg.se.fq.gz \
  --assembly /path/to/assembly.fa.gz \
  --threads 32 \
  --run-bracken \
  --bracken-levels "K P C O F G S" \
  --read-length 150
```

### Example 2: Run All Samples from TSV

```bash
# Run with default settings
bash run_all_samples.sh samples.tsv

# Run with custom thread count and Bracken options
THREADS=16 BRACKEN_MIN_READS=5 bash run_all_samples.sh samples.tsv

# Use alternative samples file
bash run_all_samples.sh samples.multiple.tsv
```

### Example 3: Dry Run (Preview Commands)

```bash
# Most of the wrapper scripts support --dry-run or similar modes
# Check individual scripts for options
```

## Advanced Usage

### Custom Kraken Database

```bash
KRAKENDB=/path/to/custom/kraken/db bash run_all_samples.sh samples.tsv
```

### Copy Instead of Symlink

```bash
# Useful if output directory is on a different filesystem
STAGE_MODE=copy bash run_all_samples.sh samples.tsv
```

### Different Read Lengths for Bracken

```bash
READ_LENGTH=100 bash run_all_samples.sh samples.tsv
```

### Higher Confidence Threshold

```bash
CONFIDENCE=0.1 bash run_all_samples.sh samples.tsv
```

### Disable Bracken

```bash
RUN_BRACKEN=0 bash run_all_samples.sh samples.tsv
```

## External Dependencies

The workflow uses:
- **Kraken2** – Taxonomic classification
- **Bracken** – Abundance re-estimation
- **KrakenTools** – Report processing (combine_kreports.py)
- **Python** – Report filtering and data processing
- **seqkit, pigz, parallel, samtools** – Bioinformatics utilities

## Output Analysis

### Inspect Results

```bash
# View Kraken report
head -30 imp/BHC01/Analysis/taxonomy/kraken_k2_core_nt_20250609/mg/kraken.report

# View Bracken abundance
cat imp/BHC01/Analysis/taxonomy/bracken_k2_core_nt_20250609/mg/bracken.report

# Check status logs
cat imp/BHC01/status/logs/checkpoints.mg.log
```

## Troubleshooting

### Kraken Database Not Found
```
Error: Kraken DB not found: $KRAKENDB
```
Solution: Ensure `--krakendb` or `KRAKENDB` points to valid database directory

### Sample Directory Structure
```
Error: input not found: ...
```
Solution: Verify preprocessing files exist in `${sample}/Preprocessing/`

### Out of Memory
```
--memory-mapping  # Use memory-mapped database (slower, less memory)
```

## Related Documentation

- See `SETUP` for initial environment setup
- See original `README` for additional context
- See `kraken_env.yml` for full environment specification

## Notes

- Large input files are symlinked by default to conserve space
- Use `--stage-mode copy` if symlinks cause filesystem issues
- Checkpoint logs help track workflow progress and diagnose issues
- The pipeline creates output directories automatically

## Support

For issues or questions, refer to:
1. Individual script usage: `bash run_kraken_taxonomy_clean_final_v6.sh --help`
2. Checkpoint logs in `${SAMPLE}/status/logs/`
3. Workflow logs in `${SAMPLE}/log_cluster_jobs/${TYPE}/`
