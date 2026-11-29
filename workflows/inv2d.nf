include { INV2D } from '../modules/inv2d'

/*
 * One INV2D task per period and batch of chains.
 * Takes tuples (period, data directory), emits tuples (period, [batch files]).
 */
workflow RUN_INV2D {
    take:
    inputs

    main:
    if (params.inv2d_n_chains % params.inv2d_chains_per_task != 0) {
        error "inv2d_n_chains (${params.inv2d_n_chains}) must be a multiple of inv2d_chains_per_task (${params.inv2d_chains_per_task})"
    }
    def n_batches = params.inv2d_n_chains.intdiv(params.inv2d_chains_per_task)
    batches = INV2D(inputs.combine(channel.of(0..<n_batches)))
        .groupTuple(size: n_batches)

    emit:
    batches
}
