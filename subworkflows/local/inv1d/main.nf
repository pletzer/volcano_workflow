include { INV1D } from '../../../modules/local/inv1d/main'

/*
 * Split the grid point directories <lon>-<lat> written by MAKE_GRID into blocks of up to
 * n_lons x n_lats points. Returns one tuple (lons, lats, directories) per block, with the
 * coordinates as strings, exactly as in the directory names.
 */
def gridBlocks(dirs, n_lons, n_lats) {
    def points = dirs.collect { dir ->
        def match = dir.name =~ /^(-?[0-9.]+)-(-?[0-9.]+)$/
        if (!match.matches()) {
            error "unexpected grid point directory name: ${dir.name}"
        }
        [lon: match.group(1), lat: match.group(2), dir: dir]
    }
    // sort the coordinates so that the blocks, and hence the cached tasks, are the same in every run
    def lon_blocks = points.collect { p -> p.lon }.unique().sort { lon -> lon.toDouble() }.collate(n_lons)
    def lat_blocks = points.collect { p -> p.lat }.unique().sort { lat -> lat.toDouble() }.collate(n_lats)
    return lon_blocks.collectMany { lons ->
        lat_blocks.collect { lats ->
            def block = points.findAll { p -> p.lon in lons && p.lat in lats }
            if (block.size() != lons.size() * lats.size()) {
                error "the grid is not rectangular: ${block.size()} grid points in the block ${lons} x ${lats}"
            }
            tuple(lons, lats, block.collect { p -> p.dir })
        }
    }
}

/*
 * One INV1D task per block of grid points.
 * Takes the list of grid point directories <lon>-<lat> and the list of periods.
 */
workflow RUN_INV1D {
    take:
    ch_grid
    ch_periods

    main:
    ch_blocks = ch_grid
        .flatMap { points -> gridBlocks([points].flatten(), params.inv1d_block_lons, params.inv1d_block_lats) }
        .map { lons, lats, dirs ->
            tuple([id: "${lons.first()}..${lons.last()} x ${lats.first()}..${lats.last()}"], lons, lats, dirs)
        }
    ch_results = INV1D(ch_blocks, ch_periods)

    emit:
    results = ch_results
}
