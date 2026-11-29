include { MERGE2D } from '../../../modules/local/merge2d/main'

/*
 * Merge the batches of chains of each period.
 * Takes tuples (meta, [batch files]), emits tuples (meta, 2D results directory).
 */
workflow RUN_MERGE2D {
    take:
    ch_batches

    main:
    // recover the results directory of each period from its files
    ch_results_2d = MERGE2D(ch_batches).map { meta, files -> tuple(meta, [files].flatten()[0].parent) }

    emit:
    results_2d = ch_results_2d
}
