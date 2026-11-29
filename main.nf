#!/usr/bin/env nextflow

/*
 * Bayesian surface-wave tomography of the Auckland volcanic field:
 *   1. INV2D     2D Rayleigh-wave velocity inversion, one task per period and batch of chains
 *   2. MERGE2D   combine the batches of chains of each period into the 2D velocity maps
 *   3. MAKE_GRID gather the 2D results into one dispersion curve per grid point
 *   4. INV1D     1D shear-wave velocity inversion, one task per batch of grid points
 *
 * The steps are the sub-workflows in workflows/, built from the processes in modules/.
 * Use --entry <INV2D|MERGE2D|MAKE_GRID|INV1D> to start at any step, reading the results of the
 * previous steps from the output directory (see ENTRY_POINTS below).
 */

include { RUN_INV2D }      from './workflows/inv2d'
include { RUN_MERGE2D }    from './workflows/merge2d'
include { RUN_MAKE_GRID }  from './workflows/make_grid'
include { RUN_INV1D }      from './workflows/inv1d'

/*
 * Nextflow silently accepts any --option on the command line, so check them against the
 * parameters declared in nextflow.config. Keep this list in sync with the params there.
 */
def checkParams() {
    def known = [
        'entry', 'batches_dir', 'results_2d_dir', 'grid_dir',
        'input', 'outdir', 'periods', 'seed', 'account', 'timestamp',
        'python_module', 'venv',
        'cell_size', 'inv2d_n_iterations', 'inv2d_burnin_iterations', 'inv2d_n_chains',
        'inv2d_chains_per_task', 'inv2d_memory', 'inv2d_time',
        'inv1d_n_iterations', 'inv1d_burnin_iterations', 'inv1d_n_chains',
        'inv1d_block_lons', 'inv1d_block_lats', 'inv1d_parallel_points', 'inv1d_cpus_per_point',
        'inv1d_memory', 'inv1d_time',
    ] as Set
    def unknown = params.keySet().findAll { name -> !(name in known) }
    if (unknown) {
        def hints = unknown.collect { name ->
            // Nextflow turns --inv2d-n-chains into inv2dNChains
            def snake = name.replace('-', '_').replaceAll(/([A-Z])/) { _all, c -> '_' + c.toLowerCase() }
            snake in known ? "--${name} (did you mean --${snake}?)" : "--${name}"
        }
        error "unknown parameter(s): ${hints.join(', ')}\nknown parameters: ${known.sort().join(', ')}"
    }
}

/*
 * Entry points, in the order of the steps. Each one reads what the previous step published:
 *   INV2D      params.input/<period>s/data
 *   MERGE2D    params.batches_dir/<period>s/batch_<b>.npz    (default <outdir>/2D_batches)
 *   MAKE_GRID  params.results_2d_dir/<period>s/              (default <outdir>/2D)
 *   INV1D      params.grid_dir/<lon>-<lat>/disp.disp         (default <outdir>/grid)
 */
def ENTRY_POINTS = ['INV2D', 'MERGE2D', 'MAKE_GRID', 'INV1D']

workflow {
    checkParams()
    if (!(params.entry in ENTRY_POINTS)) {
        error "unknown --entry ${params.entry}, expected one of: ${ENTRY_POINTS.join(', ')}"
    }
    def step = ENTRY_POINTS.indexOf(params.entry)

    def selected = params.periods != null ? params.periods.toString().tokenize(',')*.trim()*.toFloat() : null
    def isSelected = { period -> selected == null || (period.toFloat() in selected) }
    def periodOf = { path -> path.name.replaceAll(/s$/, '') }
    def batches_dir = params.batches_dir ?: "${params.outdir}/2D_batches"
    def results_2d_dir = params.results_2d_dir ?: "${params.outdir}/2D"
    def grid_dir = params.grid_dir ?: "${params.outdir}/grid"

    // 1. one input directory <period>s/ per period, containing data/
    def batches
    if (step == 0) {
        def inputs = channel.fromPath("${params.input}/*s", type: 'dir')
            .map { dir -> tuple(periodOf(dir), dir.resolve('data')) }
            .filter { period, _data -> isSelected(period) }
        batches = RUN_INV2D(inputs).batches
    }

    // 2. the batch files <period>s/batch_<b>.npz of each period
    def results_2d
    if (step <= 1) {
        if (step == 1) {
            batches = channel.fromPath("${batches_dir}/*s/batch_*.npz")
                .map { file -> tuple(periodOf(file.parent), file) }
                .filter { period, _file -> isSelected(period) }
                .groupTuple()
        }
        results_2d = RUN_MERGE2D(batches).results_2d
    }

    // 3. the 2D results directory of each period
    def grid
    def periods
    if (step <= 2) {
        if (step == 2) {
            results_2d = channel.fromPath("${results_2d_dir}/*s", type: 'dir')
                .map { dir -> tuple(periodOf(dir), dir) }
                .filter { period, _dir -> isSelected(period) }
        }
        def made = RUN_MAKE_GRID(results_2d)
        grid = made.grid
        periods = made.periods
    }

    // 4. the grid point directories <lon>-<lat>
    if (step == 3) {
        grid = channel.fromPath("${grid_dir}/*", type: 'dir').collect()
        // the periods of the dispersion curves: --periods, or those found in the 2D results
        def period_names = selected != null
            ? params.periods.toString().tokenize(',')*.trim()
            : channel.fromPath("${results_2d_dir}/*s", type: 'dir').map { dir -> periodOf(dir) }.toList()
        periods = (selected != null ? channel.value(period_names) : period_names)
            .map { list -> list.sort { period -> period.toFloat() } }
    }

    RUN_INV1D(grid, periods)
}
