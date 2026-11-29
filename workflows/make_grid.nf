include { MAKE_GRID } from '../modules/make_grid'

/*
 * Gather the 2D results into one dispersion curve per grid point.
 * Takes tuples (period, 2D results directory), emits the list of grid point directories
 * and the list of periods (sorted).
 */
workflow RUN_MAKE_GRID {
    take:
    results_2d

    main:
    // sort by period so that the gathered dispersion curves are in a fixed order
    gathered = results_2d.toSortedList { a, b -> a[0].toFloat() <=> b[0].toFloat() }
    periods = gathered.map { list -> list.collect { item -> item[0] } }
    dirs = gathered.map { list -> list.collect { item -> item[1] } }
    grid = MAKE_GRID(periods, dirs).map { points -> [points].flatten() }

    emit:
    grid
    periods
}
