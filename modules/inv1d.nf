process INV1D {
    tag "${lons.first()}..${lons.last()} x ${lats.first()}..${lats.last()}"
    publishDir params.outdir, mode: 'copy'

    // a block of grid points: all the combinations of lons and lats, and their directories
    input:
    tuple val(lons), val(lats), path(points)
    val periods

    // individual files rather than directories, see INV2D
    output:
    path "1D/*/*"

    script:
    def seed = params.seed != null ? "--seed=${params.seed}" : ''
    def n_workers = Math.min(params.inv1d_parallel_points, lons.size() * lats.size())
    """
    source ${params.venv}/bin/activate
    inv1D.py --data=. --results-dir=1D \\
        --lons=${lons.join(',')} --lats=${lats.join(',')} --n-workers=${n_workers} \\
        --periods ${periods.join(' ')} ${seed} \\
        --n-iterations=${params.inv1d_n_iterations} \\
        --burnin-iterations=${params.inv1d_burnin_iterations} \\
        --n-chains=${params.inv1d_n_chains}
    """
}
