include { INV2D } from '../../../modules/local/inv2d/main'

/*
 * One INV2D task per period and batch of chains.
 * Takes tuples (meta, data directory), emits tuples (meta, [batch files]) as batches and
 * the individual tuples (meta, batch file) as files.
 */
workflow RUN_INV2D {
    take:
    ch_inputs

    main:
    if (params.inv2d_n_chains % params.inv2d_chains_per_task != 0) {
        error "inv2d_n_chains (${params.inv2d_n_chains}) must be a multiple of inv2d_chains_per_task (${params.inv2d_chains_per_task})"
    }
    def n_batches = params.inv2d_n_chains.intdiv(params.inv2d_chains_per_task)
    ch_files = INV2D(ch_inputs.combine(channel.of(0..<n_batches)))
    ch_batches = ch_files.groupTuple(size: n_batches)

    emit:
    batches = ch_batches
    files   = ch_files      // one tuple (meta, batch file) per task, published in 2D_batches
}
