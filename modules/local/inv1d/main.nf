process INV1D {
    tag "${meta.id}"

    // a block of grid points: all the combinations of lons and lats, and their directories
    input:
    tuple val(meta), val(lons), val(lats), path(points)
    val periods

    // the directory of each grid point, published in 1D/
    output:
    tuple val(meta), path("1D/*", type: 'dir')

    script:
    def args = task.ext.args ?: ''
    def n_workers = Math.min(params.inv1d_parallel_points, lons.size() * lats.size())
    """
    source ${params.venv}/bin/activate
    inv1D.py --data=. --results-dir=1D \\
        --lons=${lons.join(',')} --lats=${lats.join(',')} --n-workers=${n_workers} \\
        --periods ${periods.join(' ')} ${args}
    """
}
