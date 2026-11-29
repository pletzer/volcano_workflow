include { INV2D } from '../../../modules/local/inv2d/main'

/*
 * One INV2D task per period and batch of chains.
 * Takes tuples (meta, data directory), emits tuples (meta, [batch files]).
 */
workflow RUN_INV2D {
    take:
    ch_inputs

    main:
    if (params.inv2d_n_chains % params.inv2d_chains_per_task != 0) {
        error "inv2d_n_chains (${params.inv2d_n_chains}) must be a multiple of inv2d_chains_per_task (${params.inv2d_chains_per_task})"
    }
    def n_batches = params.inv2d_n_chains.intdiv(params.inv2d_chains_per_task)
    ch_batches = INV2D(ch_inputs.combine(channel.of(0..<n_batches)))
        .groupTuple(size: n_batches)

    emit:
    batches = ch_batches
}
