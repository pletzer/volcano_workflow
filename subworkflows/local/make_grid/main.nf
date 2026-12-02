include { MAKE_GRID } from '../../../modules/local/make_grid/main'

/*
 * Gather the 2D results into one dispersion curve per grid point.
 * Takes tuples (meta, 2D results directory), emits the list of grid point directories
 * and the list of periods (sorted).
 */
workflow RUN_MAKE_GRID {
    take:
    ch_results_2d

    main:
    // sort by period so that the gathered dispersion curves are in a fixed order
    ch_gathered = ch_results_2d.toSortedList { a, b -> a[0].id.toFloat() <=> b[0].id.toFloat() }
    ch_periods = ch_gathered.map { list -> list.collect { item -> item[0].id } }
    ch_made = MAKE_GRID(ch_gathered.map { list ->
        tuple([id: 'grid'], list.collect { item -> item[0].id }, list.collect { item -> item[1] })
    })
    ch_grid = ch_made.map { _meta, points -> [points].flatten() }

    emit:
    grid    = ch_grid
    periods = ch_periods
    dirs    = ch_made       // tuple (meta, grid point directories), published in grid
}
