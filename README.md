# Kraken Taxonomy Rerun Workflow

This repository contains a bash-based workflow for rerunning taxonomic classification on IMP-style sample directories with Kraken2 and Bracken. The two core entry points are:

- `run_all_samples.sh`: loops over a tab-delimited sample sheet and launches one workflow run per sample/type combination.
- `run_kraken_taxonomy_clean_final_v6.sh`: stages inputs into the expected sample tree, runs Kraken2 on reads and contigs, combines and filters reports, and optionally runs Bracken.

The repo intentionally ignores `kraken_production_workflow/`, which is treated as a separate workflow/codebase.

## What the workflow does

For each `sample` and `type`, the workflow can:

- stage paired-end, single-end, rRNA-trimmed, and sRNA inputs into `Preprocessing/`
- stage an assembly into `Assembly/`
- run Kraken2 on paired-end reads, single-end reads, and a selected contig file
- combine PE and SE Kraken reports when both are present
- filter the combined report with a separate Python helper
- run Bracken on raw PE and SE Kraken reports
- merge PE and SE Bracken tables per taxonomic level

Supported types in the main script are:

- `mg`
- `mt`
- `mgmt`
- `sRNA-Int`
- `sRNA-Ext`

## Repository contents

```text
krakenrerun/
├── run_all_samples.sh
├── run_all_samples_dry.sh
├── run_kraken_taxonomy_clean_final_v6.sh
├── runMG.sh
├── runMT.sh
├── run_sRNA.sh
├── makeInput.pl
├── samples.tsv
├── samples.multiple.tsv
├── kraken_env.yml
├── SETUP
├── README
├── README.md
├── ids
├── all_calls.sh
├── imp/                         # sample results tree, ignored in git
└── kraken_production_workflow/  # intentionally ignored in git
```

## Environment setup

The environment file defines a `kraken_taxonomy` conda environment with the core dependencies used by the scripts:

- `python=3.11`
- `kraken2=2.1.3`
- `bracken=2.9`
- `seqkit`
- `pigz`
- `parallel`
- `samtools`
- `bedtools`
- `pandas`
- `numpy`
- `krakentools`

Create and activate it with:

```bash
conda env create -f kraken_env.yml
conda activate kraken_taxonomy
```

The older `README` file also notes a micromamba-based setup pattern:

```bash
micromamba activate /mnt/aiongpfs/users/pmay/micromamba/envs/kraken_taxonomy
```

## Inputs

The wrapper expects a TSV with this header:

```tsv
sample	type	project_root	reads_r1	reads_r2	reads_se	rrna_r1	rrna_r2	rrna_se	srna_se	assembly
```

Column meanings:

| Column | Description |
| --- | --- |
| `sample` | Sample identifier, for example `BHC01` |
| `type` | Workflow type such as `mg`, `mt`, `mgmt`, `sRNA-Int`, or `sRNA-Ext` |
| `project_root` | Root directory that contains or will contain the sample directory |
| `reads_r1`, `reads_r2` | Paired-end preprocessed reads |
| `reads_se` | Single-end preprocessed reads |
| `rrna_r1`, `rrna_r2`, `rrna_se` | rRNA-trimmed files used mainly for `mt` |
| `srna_se` | Single-end small RNA file |
| `assembly` | Assembly FASTA or FASTA.GZ |

The current `samples.tsv` contains site-specific absolute paths and can be used as a template, but it will usually need editing before reuse elsewhere.

## Expected sample layout

The scripts build and use the sample structure described in `SETUP`:

```text
${sample}/
├── Analysis/
│   └── taxonomy/
│       ├── bracken_${db_name}/${type}/
│       └── kraken_${db_name}/${type}/
├── Assembly/
├── Preprocessing/
├── Stats/${type}/
├── log_cluster_jobs/${type}/
└── status/logs/
```

Inputs are staged into this structure with `--stage-mode symlink` by default. Use `--stage-mode copy` if the run should materialize input files instead of symlinking them.

## Main workflow script

Run a single sample/type with:

```bash
bash run_kraken_taxonomy_clean_final_v6.sh \
  --sample BHC01 \
  --type mg \
  --krakendb /work/projects/imp/db/imp3/k2_core_nt_20250609 \
  --project-root /mnt/scratch/users/pmay/imp/krakenrerun \
  --reads-r1 /path/to/mg.r1.preprocessed.fq.gz \
  --reads-r2 /path/to/mg.r2.preprocessed.fq.gz \
  --reads-se /path/to/mg.se.preprocessed.fq.gz \
  --assembly /path/to/mgmt.assembly.merged.fa.gz \
  --threads 32 \
  --run-bracken \
  --stage-mode symlink \
  --combine-kreports /work/projects/imp/imp3/submodules/KrakenTools/combine_kreports.py \
  --filter-script /work/projects/imp/imp3/workflow/scripts/filter_kraken_report.py \
  --report-minimizer
```

Required arguments:

- `--sample`
- `--type`
- `--krakendb`
- `--project-root`

Important optional arguments:

- `--reads-r1`, `--reads-r2`, `--reads-se`
- `--rrna-r1`, `--rrna-r2`, `--rrna-se`
- `--srna-se`
- `--assembly`
- `--assembly-name`
- `--threads`
- `--confidence`
- `--min-hit-groups`
- `--run-bracken`
- `--bracken-levels`
- `--bracken-min-reads`
- `--read-length`
- `--combine-kreports`
- `--filter-script`
- `--report-minimizer`
- `--memory-mapping`
- `--stage-mode symlink|copy`

Behavior worth knowing from the script:

- If `project_root` already ends with the sample name, that directory is treated as the sample root.
- If no assembly is explicitly named, the script can infer `mg`, `mt`, or `mgmt` from the assembly filename.
- For contigs, the script looks for `mgmt.assembly.merged.fa(.gz)` first, then `mg`, then `mt`.
- Bracken is run on the raw PE and SE Kraken reports, and the two Bracken tables are merged afterward.
- Combined Kraken read reports are filtered only when `--filter-script` is provided.

## Batch wrapper

Run all rows in a TSV with:

```bash
bash run_all_samples.sh samples.tsv
```

The wrapper reads the first positional argument as the sample sheet, defaulting to `samples.tsv`. It forwards the workflow settings through environment variables.

Default wrapper settings from `run_all_samples.sh`:

```bash
THREADS=32
CONFIDENCE=0.0
MIN_HIT_GROUPS=2
STAGE_MODE=symlink
BRACKEN_LEVELS="K P C O F G S"
BRACKEN_MIN_READS=10
READ_LENGTH=150
RUN_BRACKEN=1
REPORT_MINIMIZER=1
MEMORY_MAPPING=0
KRAKENDB=/work/projects/imp/db/imp3/k2_core_nt_20250609
COMBINE_KREPORTS=/work/projects/imp/imp3/submodules/KrakenTools/combine_kreports.py
FILTER_SCRIPT=/work/projects/imp/imp3/workflow/scripts/filter_kraken_report.py
```

Example:

```bash
THREADS=16 \
KRAKENDB=/path/to/kraken_db \
STAGE_MODE=copy \
bash run_all_samples.sh samples.tsv
```

`run_all_samples_dry.sh` is a companion dry-run helper that prints the commands it would execute without launching them.

## Outputs

Per sample and type, the workflow writes into:

- `Analysis/taxonomy/kraken_${db_name}/${type}/`
- `Analysis/taxonomy/bracken_${db_name}/${type}/`
- `status/logs/`
- `log_cluster_jobs/${type}/`

Typical Kraken outputs include:

- `${type}.pe.kraken.output.gz`
- `${type}.pe.kraken.report`
- `${type}.se.kraken.output.gz`
- `${type}.se.kraken.report`
- `${type}.kraken.unfiltered.report`
- `${type}.kraken.report`
- `*.assembly*.kraken.output.gz`
- `*.assembly*.kraken.report`

Typical Bracken outputs include:

- `${type}.pe.${level}.bracken`
- `${type}.se.${level}.bracken`
- `${type}.combined.${level}.bracken`

Important logs include:

- `status/logs/checkpoints.${type}.log`
- `status/logs/kraken_reads.${type}.pe.log`
- `status/logs/kraken_reads.${type}.se.log`
- `status/logs/kraken_reads.${type}.combine.log`
- `status/logs/kraken_reads.${type}.filter.log`
- `status/logs/kraken_contigs.${type}.log`
- `status/logs/bracken.${type}.log`
- `log_cluster_jobs/${type}/${sample}.${type}.${db_name}.workflow.log`

## Helper scripts

This repository also contains a few convenience files:

- `runMG.sh`, `runMT.sh`, and `run_sRNA.sh` are example one-off launch scripts.
- `makeInput.pl` appears to help generate or reshape input tables.
- `all_calls.sh` stores a large collection of generated command lines.
- `ids` is a small project-specific helper data file.

## Git notes

The git ignore rules are set up to keep the repository focused on code and documentation:

- `kraken_production_workflow/` is ignored
- `imp/` sample/result directories are ignored
- local scratch files such as `.codex` and common log/temp files are ignored
