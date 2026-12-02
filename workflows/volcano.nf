/*
 * Bayesian surface-wave tomography of the Auckland volcanic field:
 *   1. INV2D     2D Rayleigh-wave velocity inversion, one task per period and batch of chains
 *   2. MERGE2D   combine the batches of chains of each period into the 2D velocity maps
 *   3. MAKE_GRID gather the 2D results into one dispersion curve per grid point
 *   4. INV1D     1D shear-wave velocity inversion, one task per batch of grid points
 *
 * Each step is a subworkflow in subworkflows/local, built from the process in modules/local.
 * --entry starts the workflow at any step, reading the results of the previous steps:
 *   INV2D      params.input/<period>s/data
 *   MERGE2D    params.batches_dir/<period>s/batch_<b>.npz    (default <outdir>/2D_batches)
 *   MAKE_GRID  params.results_2d_dir/<period>s/              (default <outdir>/2D)
 *   INV1D      params.grid_dir/<lon>-<lat>/disp.disp         (default <outdir>/grid)
 */

include { RUN_INV2D }      from '../subworkflows/local/inv2d/main'
include { RUN_MERGE2D }    from '../subworkflows/local/merge2d/main'
include { RUN_MAKE_GRID }  from '../subworkflows/local/make_grid/main'
include { RUN_INV1D }      from '../subworkflows/local/inv1d/main'

// the meta map of a <period>s path
def metaOf(path) {
    return [id: path.name.replaceAll(/s$/, '')]
}

// true if no --periods were given, or if the period of meta is among them
def isSelected(meta, selected) {
    return selected == null || (meta.id.toFloat() in selected)
}

workflow VOLCANO {
    main:
    // in the order of the steps
    def ENTRY_POINTS = ['INV2D', 'MERGE2D', 'MAKE_GRID', 'INV1D']
    if (!(params.entry in ENTRY_POINTS)) {
        error "unknown --entry ${params.entry}, expected one of: ${ENTRY_POINTS.join(', ')}"
    }
    def step = ENTRY_POINTS.indexOf(params.entry)

    def selected = params.periods != null ? params.periods.toString().tokenize(',')*.trim()*.toFloat() : null
    def batches_dir = params.batches_dir ?: "${params.outdir}/2D_batches"
    def results_2d_dir = params.results_2d_dir ?: "${params.outdir}/2D"
    def grid_dir = params.grid_dir ?: "${params.outdir}/grid"

    // what is published: only the steps that run
    ch_pub_batches = channel.empty()
    ch_pub_2d = channel.empty()
    ch_pub_grid = channel.empty()

    // 1. one input directory <period>s/ per period, containing data/
    def ch_batches
    if (step == 0) {
        def ch_inputs = channel.fromPath("${params.input}/*s", type: 'dir')
            .map { dir -> tuple(metaOf(dir), dir.resolve('data')) }
            .filter { meta, _data -> isSelected(meta, selected) }
        def inv2d = RUN_INV2D(ch_inputs)
        ch_batches = inv2d.batches
        ch_pub_batches = inv2d.files
    }

    // 2. the batch files <period>s/batch_<b>.npz of each period
    def ch_results_2d
    if (step <= 1) {
        if (step == 1) {
            ch_batches = channel.fromPath("${batches_dir}/*s/batch_*.npz")
                .map { file -> tuple(metaOf(file.parent), file) }
                .filter { meta, _file -> isSelected(meta, selected) }
                .groupTuple()
        }
        def merge2d = RUN_MERGE2D(ch_batches)
        ch_results_2d = merge2d.results_2d
        ch_pub_2d = merge2d.files
    }

    // 3. the 2D results directory of each period
    def ch_grid
    def ch_periods
    if (step <= 2) {
        if (step == 2) {
            ch_results_2d = channel.fromPath("${results_2d_dir}/*s", type: 'dir')
                .map { dir -> tuple(metaOf(dir), dir) }
                .filter { meta, _dir -> isSelected(meta, selected) }
        }
        def made = RUN_MAKE_GRID(ch_results_2d)
        ch_grid = made.grid
        ch_periods = made.periods
        ch_pub_grid = made.dirs
    }

    // 4. the grid point directories <lon>-<lat>
    if (step == 3) {
        ch_grid = channel.fromPath("${grid_dir}/*", type: 'dir').collect()
        // the periods of the dispersion curves: --periods, or those found in the 2D results
        def ch_names = selected != null
            ? channel.value(params.periods.toString().tokenize(',')*.trim())
            : channel.fromPath("${results_2d_dir}/*s", type: 'dir').map { dir -> metaOf(dir).id }.toList()
        ch_periods = ch_names.map { list -> list.sort { period -> period.toFloat() } }
    }

    RUN_INV1D(ch_grid, ch_periods)

    emit:
    batches = ch_pub_batches    // (meta, batch file) of INV2D
    results_2d = ch_pub_2d      // (meta, files) of MERGE2D
    grid = ch_pub_grid          // (meta, grid point directories) of MAKE_GRID
    results_1d = RUN_INV1D.out.results  // (meta, files) of INV1D
}
