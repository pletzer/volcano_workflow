include { MERGE2D } from '../modules/merge2d'

/*
 * Merge the batches of chains of each period.
 * Takes tuples (period, [batch files]), emits tuples (period, 2D results directory).
 */
workflow RUN_MERGE2D {
    take:
    batches

    main:
    // recover the results directory of each period from its files
    results_2d = MERGE2D(batches).map { period, files -> tuple(period, [files].flatten()[0].parent) }

    emit:
    results_2d
}
